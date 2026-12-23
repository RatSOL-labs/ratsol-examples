// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Tally} from "../src/Tally.sol";
import {TallyBuggy} from "../src/mutants/TallyBuggy.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// The same twelve scenarios as `lake exe tallyScenarios` in ratsol-lean, which runs them on the Yul
/// semantics. Storage is read and set with vm.load and vm.store: `counts[a]` at
/// keccak256(abi.encode(a, 0)), `total` at slot 1 and `cap` at slot 2. The cap is 10 in every scenario.
/// Scenarios 10 to 12 check the constructor, which ratsol-lean runs from the creation code.
contract TallyTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);
    bytes32 constant TOTAL = bytes32(uint256(1));

    function slotOf(address a) internal pure returns (bytes32) {
        return keccak256(abi.encode(a, uint256(0)));
    }

    function countOf(address t, address a) internal view returns (uint256) {
        return uint256(vm.load(t, slotOf(a)));
    }

    function totalOf(address t) internal view returns (uint256) {
        return uint256(vm.load(t, TOTAL));
    }

    function send(address t, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = t.call{value: value}(data);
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

    function add(address t, address from, uint256 x) internal returns (bool ok, bytes memory ret) {
        (ok, ret) = send(t, from, 0, abi.encodeWithSelector(Tally.add.selector, x));
    }

    function test_1_addBelowCap() public {
        Tally t = new Tally(10);
        vm.store(address(t), slotOf(ALICE), bytes32(uint256(2)));
        vm.store(address(t), TOTAL, bytes32(uint256(5)));
        (bool ok,) = add(address(t), ALICE, 3);
        require(ok && countOf(address(t), ALICE) == 5 && totalOf(address(t)) == 8);
    }

    function test_2_addAboveCap() public {
        Tally t = new Tally(10);
        (bool ok,) = add(address(t), ALICE, 25);
        require(ok && countOf(address(t), ALICE) == 10 && totalOf(address(t)) == 10);
    }

    function test_3_addAtCap() public {
        Tally t = new Tally(10);
        (bool ok,) = add(address(t), ALICE, 10);
        require(ok && countOf(address(t), ALICE) == 10 && totalOf(address(t)) == 10);
    }

    function test_4_addKeepsOtherCounts() public {
        Tally t = new Tally(10);
        vm.store(address(t), slotOf(BOB), bytes32(uint256(9)));
        vm.store(address(t), TOTAL, bytes32(uint256(9)));
        (bool ok,) = add(address(t), ALICE, 4);
        require(ok && countOf(address(t), ALICE) == 4 && countOf(address(t), BOB) == 9);
        require(totalOf(address(t)) == 13);
    }

    function test_5_addWithValueReverts() public {
        Tally t = new Tally(10);
        (bool ok,) = send(address(t), ALICE, 1, abi.encodeWithSelector(Tally.add.selector, 3));
        require(!ok && countOf(address(t), ALICE) == 0);
    }

    function test_6_countOverflowPanics() public {
        Tally t = new Tally(10);
        vm.store(address(t), slotOf(ALICE), bytes32(type(uint256).max));
        (bool ok, bytes memory ret) = add(address(t), ALICE, 1);
        require(!ok && keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11)));
        require(countOf(address(t), ALICE) == type(uint256).max);
    }

    function test_7_totalOverflowPanics() public {
        Tally t = new Tally(10);
        vm.store(address(t), TOTAL, bytes32(type(uint256).max));
        (bool ok, bytes memory ret) = add(address(t), ALICE, 1);
        require(!ok && keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11)));
        require(countOf(address(t), ALICE) == 0 && totalOf(address(t)) == type(uint256).max);
    }

    function test_8_getter() public {
        Tally t = new Tally(10);
        vm.store(address(t), slotOf(BOB), bytes32(uint256(9)));
        (bool ok, bytes memory ret) = send(address(t), ALICE, 0, abi.encodeWithSelector(t.counts.selector, BOB));
        require(ok && abi.decode(ret, (uint256)) == 9);
    }

    function test_9_mutantAddAboveCap() public {
        TallyBuggy t = new TallyBuggy(10);
        (bool ok,) = add(address(t), ALICE, 25);
        require(ok && countOf(address(t), ALICE) == 25 && totalOf(address(t)) == 25);
    }

    function test_10_constructorSetsCap() public {
        vm.prank(ALICE);
        Tally t = new Tally(10);
        require(keccak256(address(t).code) == keccak256(type(Tally).runtimeCode));
        (bool ok, bytes memory ret) = send(address(t), BOB, 0, abi.encodeWithSelector(t.cap.selector));
        require(ok && abi.decode(ret, (uint256)) == 10 && totalOf(address(t)) == 0);
    }

    function test_11_addAboveCapAfterDeployment() public {
        vm.prank(ALICE);
        Tally t = new Tally(10);
        (bool ok,) = add(address(t), ALICE, 25);
        require(ok && countOf(address(t), ALICE) == 10 && totalOf(address(t)) == 10);
    }

    function test_12_shortConstructorArgumentReverts() public {
        require(deployRaw(ALICE, 0, bytes.concat(type(Tally).creationCode, hex"010203")) == address(0));
    }
}
