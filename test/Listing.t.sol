// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Listing} from "../src/Listing.sol";
import {ListingTruncatedPrice} from "../src/mutants/ListingTruncatedPrice.sol";
import {ListingWrongTag} from "../src/mutants/ListingWrongTag.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// The same sixteen scenarios as `lake exe listingScenarios` in ratsol-lean, which runs them on the
/// Yul semantics. Storage is read and set with vm.load and vm.store as whole slots, following
/// Solidity's storage layout: slot 0 holds `seller` in its low 160 bits and `price` above them; slot 1
/// holds, from its low end, `expiry` (64 bits), `extensions` (8 bits) and `tag` (32 bits); slot 2 holds
/// `terms`. Scenarios 1 to 15 deploy a listing, then set the three slots, so each starts from the same
/// storage as in ratsol-lean. Scenario 16 checks the constructor.
contract ListingTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);

    /// The six fields, `tag` as the number its four bytes write.
    struct Fields {
        uint256 price;
        uint256 expiry;
        uint256 extensions;
        uint256 tag;
        uint256 terms;
    }

    function fields() internal pure returns (Fields memory) {
        return Fields(100, 1000, 3, 0xaabbccdd, 7);
    }

    /// Sets the three slots, with ALICE as the seller.
    function setStorage(address l, Fields memory f) internal {
        vm.store(l, bytes32(uint256(0)), bytes32(uint256(uint160(ALICE)) | (f.price << 160)));
        vm.store(l, bytes32(uint256(1)), bytes32(f.expiry | (f.extensions << 64) | (f.tag << 72)));
        vm.store(l, bytes32(uint256(2)), bytes32(f.terms));
    }

    /// Whether the three slots hold exactly `f`, with ALICE as the seller.
    function holds(address l, Fields memory f) internal view returns (bool) {
        return uint256(vm.load(l, bytes32(uint256(0)))) == uint256(uint160(ALICE)) | (f.price << 160)
            && uint256(vm.load(l, bytes32(uint256(1)))) == f.expiry | (f.extensions << 64) | (f.tag << 72)
            && uint256(vm.load(l, bytes32(uint256(2)))) == f.terms;
    }

    function send(address l, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = l.call{value: value}(data);
    }

    function newListing(Fields memory f) internal returns (address l) {
        l = address(new Listing());
        setStorage(l, f);
    }

    function isError(bytes memory ret, string memory message) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", message));
    }

    function isOverflow(bytes memory ret) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11));
    }

    function test_1_raiseAdds() public {
        Fields memory f = fields();
        address l = newListing(f);
        (bool ok,) = send(l, ALICE, 0, abi.encodeWithSelector(Listing.raise.selector, 5));
        require(ok);
        f.price = 105;
        require(holds(l, f));
    }

    function test_2_raiseOverflowReverts() public {
        Fields memory f = fields();
        f.price = type(uint96).max;
        address l = newListing(f);
        (bool ok, bytes memory ret) = send(l, ALICE, 0, abi.encodeWithSelector(Listing.raise.selector, 1));
        require(!ok && isOverflow(ret));
        require(holds(l, f));
    }

    function test_3_otherCannotRaise() public {
        address l = newListing(fields());
        (bool ok, bytes memory ret) = send(l, BOB, 0, abi.encodeWithSelector(Listing.raise.selector, 5));
        require(!ok && isError(ret, "not seller"));
        require(holds(l, fields()));
    }

    function test_4_dirtyUint96Reverts() public {
        address l = newListing(fields());
        (bool ok, bytes memory ret) =
            send(l, ALICE, 0, abi.encodeWithSelector(Listing.raise.selector, (uint256(1) << 96) | 5));
        require(!ok && ret.length == 0);
    }

    function test_5_extendWritesExpiryAndExtensions() public {
        Fields memory f = fields();
        address l = newListing(f);
        (bool ok,) = send(l, ALICE, 0, abi.encodeWithSelector(Listing.extend.selector, type(uint64).max));
        require(ok);
        f.expiry = type(uint64).max;
        f.extensions = 4;
        require(holds(l, f));
    }

    function test_6_extendMustBeLater() public {
        address l = newListing(fields());
        (bool ok, bytes memory ret) = send(l, ALICE, 0, abi.encodeWithSelector(Listing.extend.selector, 1000));
        require(!ok && isError(ret, "not later"));
        require(holds(l, fields()));
    }

    function test_7_extensionsOverflowReverts() public {
        Fields memory f = fields();
        f.extensions = 255;
        address l = newListing(f);
        (bool ok, bytes memory ret) = send(l, ALICE, 0, abi.encodeWithSelector(Listing.extend.selector, 2000));
        require(!ok && isOverflow(ret));
        require(holds(l, f));
    }

    function test_8_dirtyUint64Reverts() public {
        address l = newListing(fields());
        (bool ok, bytes memory ret) =
            send(l, ALICE, 0, abi.encodeWithSelector(Listing.extend.selector, (uint256(1) << 64) + 2000));
        require(!ok && ret.length == 0);
    }

    function test_9_describeWritesTagAndTerms() public {
        Fields memory f = fields();
        address l = newListing(f);
        (bool ok,) = send(
            l, ALICE, 0, abi.encodeCall(Listing.describe, (bytes4(0x01020304), bytes32(type(uint256).max)))
        );
        require(ok);
        f.tag = 0x01020304;
        f.terms = type(uint256).max;
        require(holds(l, f));
    }

    function test_10_dirtyBytes4Reverts() public {
        address l = newListing(fields());
        (bool ok, bytes memory ret) = send(
            l, ALICE, 0, abi.encodeWithSelector(Listing.describe.selector, (uint256(0x01020304) << 224) | 1, 9)
        );
        require(!ok && ret.length == 0);
        require(holds(l, fields()));
    }

    function test_11_isTagged() public {
        Listing l = Listing(newListing(fields()));
        vm.prank(BOB);
        require(l.isTagged(0xaabbccdd));
        vm.prank(BOB);
        require(!l.isTagged(0xaabbccde));
    }

    function test_12_getters() public {
        Listing l = Listing(newListing(fields()));
        vm.prank(BOB);
        require(l.seller() == ALICE);
        vm.prank(BOB);
        require(l.price() == 100);
        vm.prank(BOB);
        require(l.expiry() == 1000);
        vm.prank(BOB);
        require(l.extensions() == 3);
        vm.prank(BOB);
        require(l.tag() == 0xaabbccdd);
        vm.prank(BOB);
        require(l.terms() == bytes32(uint256(7)));
    }

    function test_13_describeWithValueReverts() public {
        address l = newListing(fields());
        (bool ok, bytes memory ret) =
            send(l, ALICE, 1, abi.encodeCall(Listing.describe, (bytes4(0x00000001), bytes32(uint256(9)))));
        require(!ok && ret.length == 0);
    }

    function test_14_mutantRaiseWraps() public {
        Fields memory f = fields();
        f.price = type(uint96).max;
        address l = address(new ListingTruncatedPrice());
        setStorage(l, f);
        (bool ok,) = send(l, ALICE, 0, abi.encodeWithSelector(Listing.raise.selector, 1));
        require(ok);
        f.price = 0;
        require(holds(l, f));
    }

    function test_15_mutantTagFromTheTerms() public {
        Fields memory f = fields();
        address l = address(new ListingWrongTag());
        setStorage(l, f);
        f.terms = (uint256(0x05060708) << 224) | 9;
        (bool ok,) =
            send(l, ALICE, 0, abi.encodeCall(Listing.describe, (bytes4(0x01020304), bytes32(f.terms))));
        require(ok);
        f.tag = 0x05060708;
        require(holds(l, f));
    }

    function test_16_constructorSetsSeller() public {
        vm.prank(ALICE);
        Listing l = new Listing();
        require(keccak256(address(l).code) == keccak256(type(Listing).runtimeCode));
        require(holds(address(l), Fields(0, 0, 0, 0, 0)));
    }
}
