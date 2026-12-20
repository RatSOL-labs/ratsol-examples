// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Receiver} from "../src/Receiver.sol";
import {ReceiverBuggy} from "../src/mutants/ReceiverBuggy.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// The same eight scenarios as `lake exe receiverScenarios` in ratsol-lean, which runs them on the
/// Yul semantics. Storage is read with vm.load: slot 0 is `received`, slot 1 is `fallbackCalls`.
contract ReceiverTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    bytes4 constant UNKNOWN = 0x12345678;

    function slot(address r, uint256 i) internal view returns (uint256) {
        return uint256(vm.load(r, bytes32(i)));
    }

    function send(address r, uint256 value, bytes memory data) internal returns (bool ok, bytes memory ret) {
        vm.deal(ALICE, value);
        vm.prank(ALICE);
        (ok, ret) = r.call{value: value}(data);
    }

    function test_1_plainTransferIsCounted() public {
        Receiver r = new Receiver();
        (bool ok,) = send(address(r), 5, "");
        require(ok && slot(address(r), 0) == 5 && slot(address(r), 1) == 0);
    }

    function test_2_emptyCallWithoutValue() public {
        Receiver r = new Receiver();
        (bool ok,) = send(address(r), 0, "");
        require(ok && slot(address(r), 0) == 0 && slot(address(r), 1) == 0);
    }

    function test_3_unknownSelectorRunsFallback() public {
        Receiver r = new Receiver();
        (bool ok,) = send(address(r), 0, abi.encodeWithSelector(UNKNOWN));
        require(ok && slot(address(r), 0) == 0 && slot(address(r), 1) == 1);
    }

    function test_4_unknownSelectorWithValueReverts() public {
        Receiver r = new Receiver();
        (bool ok,) = send(address(r), 1, abi.encodeWithSelector(UNKNOWN));
        require(!ok);
    }

    function test_5_shortCalldataRunsFallback() public {
        Receiver r = new Receiver();
        (bool ok,) = send(address(r), 0, hex"0102");
        require(ok && slot(address(r), 0) == 0 && slot(address(r), 1) == 1);
    }

    function test_6_getter() public {
        Receiver r = new Receiver();
        vm.store(address(r), bytes32(0), bytes32(uint256(7)));
        (bool ok, bytes memory ret) = send(address(r), 0, abi.encodeWithSelector(r.received.selector));
        require(ok && abi.decode(ret, (uint256)) == 7);
    }

    function test_7_overflowPanics() public {
        Receiver r = new Receiver();
        vm.store(address(r), bytes32(0), bytes32(type(uint256).max));
        (bool ok, bytes memory ret) = send(address(r), 1, "");
        require(!ok && keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11)));
        require(slot(address(r), 0) == type(uint256).max);
    }

    function test_8_mutantKeepsValueOnUnknownSelector() public {
        ReceiverBuggy r = new ReceiverBuggy();
        (bool ok,) = send(address(r), 1, abi.encodeWithSelector(UNKNOWN));
        // The ether stays in the contract but is not counted in `received`.
        require(ok && slot(address(r), 0) == 0 && slot(address(r), 1) == 1 && address(r).balance == 1);
    }
}
