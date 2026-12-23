// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Owner} from "../src/Owner.sol";
import {OwnerBuggy} from "../src/mutants/OwnerBuggy.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

// Same scenarios as ratsol-lean/test/RatsolTest/Owner/Scenarios.lean, run on the real EVM (differential check).
// Scenarios 8 and 9 check the constructor, which ratsol-lean runs from the creation code.
contract OwnerTest {
    Vm constant vm = Vm(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);
    bytes4 constant SEL = 0x13af4035;

    function deploy() internal returns (Owner o) {
        vm.prank(ALICE);
        o = new Owner();
    }

    /// Deploys `init` (creation code followed by constructor arguments) from `from` with `value` wei;
    /// address(0) if the deployment reverted.
    function deployRaw(address from, uint256 value, bytes memory init) internal returns (address a) {
        vm.deal(from, value);
        vm.prank(from);
        assembly {
            a := create(value, add(init, 32), mload(init))
        }
    }

    function test_1_ownerSetsOwner() public {
        Owner o = deploy();
        vm.prank(ALICE);
        o.setOwner(BOB);
        require(o.owner() == BOB);
    }

    function test_2_nonOwnerReverts() public {
        Owner o = deploy();
        vm.prank(BOB);
        (bool ok,) = address(o).call(abi.encodeWithSelector(SEL, BOB));
        require(!ok);
    }

    function test_3_getter() public {
        Owner o = deploy();
        require(o.owner() == ALICE);
    }

    function test_4_valueReverts() public {
        Owner o = deploy();
        vm.deal(ALICE, 1);
        vm.prank(ALICE);
        (bool ok,) = address(o).call{value: 1}(abi.encodeWithSelector(SEL, BOB));
        require(!ok);
    }

    function test_5_dirtyAddressReverts() public {
        Owner o = deploy();
        vm.prank(ALICE);
        (bool ok,) = address(o).call(abi.encodeWithSelector(SEL, uint256(2 ** 200) + uint160(BOB)));
        require(!ok);
    }

    function test_6_upperBitsPreserved() public {
        Owner o = deploy();
        vm.store(address(o), 0, bytes32(uint256(2 ** 170) + uint160(ALICE)));
        vm.prank(ALICE);
        o.setOwner(BOB);
        require(uint256(vm.load(address(o), 0)) == uint256(2 ** 170) + uint160(BOB));
    }

    function test_7_mutantNonOwnerSucceeds() public {
        vm.prank(ALICE);
        OwnerBuggy o = new OwnerBuggy();
        vm.prank(BOB);
        o.setOwner(BOB);
        require(o.owner() == BOB);
    }

    function test_8_constructorSetsOwner() public {
        Owner o = deploy();
        require(keccak256(address(o).code) == keccak256(type(Owner).runtimeCode));
        require(uint256(vm.load(address(o), 0)) == uint160(ALICE));
        vm.prank(BOB);
        require(o.owner() == ALICE);
    }

    function test_9_constructorWithValueReverts() public {
        require(deployRaw(ALICE, 1, type(Owner).creationCode) == address(0));
    }
}
