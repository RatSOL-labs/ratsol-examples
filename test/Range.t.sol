// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Range} from "../src/Range.sol";
import {RangeBuggy} from "../src/mutants/RangeBuggy.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// The same thirteen scenarios as `lake exe rangeScenarios` in ratsol-lean, which runs them on the
/// Yul semantics. Storage is read and set with vm.load and vm.store as whole slots, following
/// Solidity's storage layout: slot 0 holds `low` in its low 128 bits and `high` in its high 128 bits;
/// slot 1 holds `keeper` in its low 160 bits and `frozen` in the byte above them. Scenarios 1 to 12
/// deploy a range, then set both slots, so each starts from the same storage as in ratsol-lean.
/// Scenario 13 checks the constructor, which ratsol-lean runs from the creation code.
contract RangeTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);

    /// Sets both slots, as `runRange` in ratsol-lean does: `low` and `high` in slot 0, `keeper` and
    /// `frozen` in slot 1.
    function setStorage(address r, uint256 low, uint256 high, address keeper, bool frozen) internal {
        vm.store(r, bytes32(uint256(0)), bytes32(low | (high << 128)));
        vm.store(r, bytes32(uint256(1)), bytes32(uint256(uint160(keeper)) | (uint256(frozen ? 1 : 0) << 160)));
    }

    function slot(address r, uint256 k) internal view returns (uint256) {
        return uint256(vm.load(r, bytes32(k)));
    }

    function send(address r, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = r.call{value: value}(data);
    }

    function include(address r, uint256 x) internal returns (bool ok, bytes memory ret) {
        (ok, ret) = send(r, ALICE, 0, abi.encodeWithSelector(Range.include.selector, x));
    }

    function test_1_includeLowersLow() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, address(0), false);
        (bool ok,) = include(address(r), 3);
        require(ok);
        require(r.low() == 3 && r.high() == 9);
    }

    function test_2_includeRaisesHigh() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, address(0), false);
        (bool ok,) = include(address(r), 12);
        require(ok);
        require(r.low() == 5 && r.high() == 12);
    }

    function test_3_includeInsideKeepsRange() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, address(0), false);
        (bool ok,) = include(address(r), 7);
        require(ok);
        require(slot(address(r), 0) == 5 | (9 << 128));
    }

    function test_4_frozenReverts() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, ALICE, true);
        (bool ok, bytes memory ret) = include(address(r), 3);
        require(!ok);
        require(keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", "frozen")));
        require(r.low() == 5);
    }

    function test_5_brokenRangeFailsAssert() public {
        Range r = new Range(0);
        setStorage(address(r), 9, 5, address(0), false);
        (bool ok, bytes memory ret) = include(address(r), 7);
        require(!ok);
        require(keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x01)));
        require(r.low() == 9 && r.high() == 5);
    }

    function test_6_dirtyUint128Reverts() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, address(0), false);
        (bool ok,) = include(address(r), (uint256(1) << 128) | 3);
        require(!ok);
        require(r.low() == 5);
    }

    function test_7_includeWithValueReverts() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, address(0), false);
        (bool ok,) = send(address(r), ALICE, 1, abi.encodeWithSelector(Range.include.selector, 3));
        require(!ok);
        require(r.low() == 5);
    }

    function test_8_keeperFreezes() public {
        Range r = new Range(0);
        setStorage(address(r), 0, 0, ALICE, false);
        (bool ok,) = send(address(r), ALICE, 0, abi.encodeWithSelector(Range.setFrozen.selector, true));
        require(ok);
        require(r.frozen() && r.keeper() == ALICE);
    }

    function test_9_otherCannotFreeze() public {
        Range r = new Range(0);
        setStorage(address(r), 0, 0, ALICE, false);
        (bool ok, bytes memory ret) =
            send(address(r), BOB, 0, abi.encodeWithSelector(Range.setFrozen.selector, true));
        require(!ok);
        require(keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", "not keeper")));
        require(!r.frozen());
    }

    function test_10_dirtyBoolReverts() public {
        Range r = new Range(0);
        setStorage(address(r), 0, 0, ALICE, false);
        (bool ok,) = send(address(r), ALICE, 0, abi.encodeWithSelector(Range.setFrozen.selector, 2));
        require(!ok);
        require(!r.frozen());
    }

    function test_11_getters() public {
        Range r = new Range(0);
        setStorage(address(r), 5, 9, ALICE, true);
        vm.prank(BOB);
        require(r.low() == 5);
        vm.prank(BOB);
        require(r.high() == 9);
        vm.prank(BOB);
        require(r.keeper() == ALICE);
        vm.prank(BOB);
        require(r.frozen());
    }

    function test_12_mutantInsideShrinks() public {
        RangeBuggy r = new RangeBuggy(0);
        setStorage(address(r), 5, 9, address(0), false);
        (bool ok,) = include(address(r), 7);
        require(ok);
        require(r.low() == 5 && r.high() == 7);
    }

    function test_13_constructorSetsRange() public {
        vm.prank(ALICE);
        Range r = new Range(7);
        require(keccak256(address(r).code) == keccak256(type(Range).runtimeCode));
        require(r.low() == 7 && r.high() == 7 && r.keeper() == ALICE && !r.frozen());
    }
}
