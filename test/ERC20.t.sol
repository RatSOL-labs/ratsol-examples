// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {ERC20} from "../src/ERC20.sol";
import {ERC20KeepsAllowance} from "../src/mutants/ERC20KeepsAllowance.sol";
import {ERC20SilentTransferFrom} from "../src/mutants/ERC20SilentTransferFrom.sol";
import {ERC20UncheckedAllowance} from "../src/mutants/ERC20UncheckedAllowance.sol";

interface Vm {
    struct Log {
        bytes32[] topics;
        bytes data;
        address emitter;
    }

    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function expectEmit(bool, bool, bool, bool) external;
    function expectEmit(bool, bool, bool, bool, address) external;
    function recordLogs() external;
    function getRecordedLogs() external returns (Log[] memory);
}

/// Runs ERC20 and its mutants on the EVM. ALICE deploys each token and gets its supply of 100.
contract ERC20Test {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);
    address constant CAROL = address(0xCA201);
    uint256 constant MAX = type(uint256).max;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function deploy() internal returns (ERC20) {
        vm.prank(ALICE);
        return new ERC20(100);
    }

    /// Sets a balance directly, at the slot Solidity's storage layout gives `balanceOf[a]`.
    function setBalance(address t, address a, uint256 x) internal {
        vm.store(t, keccak256(abi.encode(a, uint256(0))), bytes32(x));
    }

    function send(address t, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = t.call{value: value}(data);
    }

    function approve(address t, address owner, address spender, uint256 value) internal {
        (bool ok, bytes memory ret) = send(t, owner, 0, abi.encodeCall(ERC20.approve, (spender, value)));
        require(ok && keccak256(ret) == keccak256(abi.encode(true)));
    }

    function transferFrom(address t, address caller, address from, address to, uint256 value)
        internal
        returns (bool ok, bytes memory ret)
    {
        (ok, ret) = send(t, caller, 0, abi.encodeCall(ERC20.transferFrom, (from, to, value)));
    }

    function isError(bytes memory ret, string memory message) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", message));
    }

    function isOverflow(bytes memory ret) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11));
    }

    function test_constructorMints() public {
        vm.expectEmit(true, true, true, true);
        emit Transfer(address(0), ALICE, 100);
        ERC20 t = deploy();
        require(t.totalSupply() == 100 && t.balanceOf(ALICE) == 100 && t.balanceOf(BOB) == 0);
    }

    function test_approveSetsOneAllowance() public {
        ERC20 t = deploy();
        vm.expectEmit(true, true, true, true, address(t));
        emit Approval(ALICE, BOB, 30);
        approve(address(t), ALICE, BOB, 30);
        require(t.allowance(ALICE, BOB) == 30 && t.allowance(BOB, ALICE) == 0 && t.allowance(ALICE, CAROL) == 0);
        require(t.balanceOf(ALICE) == 100 && t.balanceOf(BOB) == 0);
    }

    function test_approveReplacesTheAllowance() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        approve(address(t), ALICE, BOB, 7);
        require(t.allowance(ALICE, BOB) == 7);
    }

    function test_transferMoves() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        vm.expectEmit(true, true, true, true, address(t));
        emit Transfer(ALICE, BOB, 40);
        vm.prank(ALICE);
        require(t.transfer(BOB, 40));
        require(t.balanceOf(ALICE) == 60 && t.balanceOf(BOB) == 40 && t.totalSupply() == 100);
        require(t.allowance(ALICE, BOB) == 30);
    }

    function test_transferToSelfKeepsBalance() public {
        ERC20 t = deploy();
        vm.prank(ALICE);
        require(t.transfer(ALICE, 40));
        require(t.balanceOf(ALICE) == 100);
    }

    function test_transferNeedsBalance() public {
        ERC20 t = deploy();
        (bool ok, bytes memory ret) = send(address(t), ALICE, 0, abi.encodeCall(ERC20.transfer, (BOB, 101)));
        require(!ok && isError(ret, "insufficient balance"));
    }

    function test_transferReceiverOverflowPanics() public {
        ERC20 t = deploy();
        setBalance(address(t), BOB, MAX);
        (bool ok, bytes memory ret) = send(address(t), ALICE, 0, abi.encodeCall(ERC20.transfer, (BOB, 1)));
        require(!ok && isOverflow(ret));
    }

    function test_transferFromLowersTheAllowance() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        vm.expectEmit(true, true, true, true, address(t));
        emit Transfer(ALICE, CAROL, 10);
        (bool ok, bytes memory ret) = transferFrom(address(t), BOB, ALICE, CAROL, 10);
        require(ok && keccak256(ret) == keccak256(abi.encode(true)));
        require(t.balanceOf(ALICE) == 90 && t.balanceOf(CAROL) == 10 && t.balanceOf(BOB) == 0);
        require(t.allowance(ALICE, BOB) == 20 && t.totalSupply() == 100);
    }

    function test_transferFromKeepsAnUnlimitedAllowance() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, MAX);
        (bool ok,) = transferFrom(address(t), BOB, ALICE, CAROL, 10);
        require(ok && t.balanceOf(CAROL) == 10 && t.allowance(ALICE, BOB) == MAX);
    }

    function test_transferFromNeedsAllowance() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        (bool ok, bytes memory ret) = transferFrom(address(t), BOB, ALICE, CAROL, 31);
        require(!ok && isError(ret, "insufficient allowance"));
        // the owner needs an allowance too
        (ok, ret) = transferFrom(address(t), ALICE, ALICE, CAROL, 1);
        require(!ok && isError(ret, "insufficient allowance"));
        require(t.balanceOf(ALICE) == 100 && t.allowance(ALICE, BOB) == 30);
    }

    function test_transferFromNeedsBalance() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 200);
        (bool ok, bytes memory ret) = transferFrom(address(t), BOB, ALICE, CAROL, 101);
        require(!ok && isError(ret, "insufficient balance"));
        require(t.allowance(ALICE, BOB) == 200);
    }

    function test_transferFromReceiverOverflowPanics() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        setBalance(address(t), CAROL, MAX);
        (bool ok, bytes memory ret) = transferFrom(address(t), BOB, ALICE, CAROL, 1);
        require(!ok && isOverflow(ret));
        require(t.allowance(ALICE, BOB) == 30);
    }

    function test_transferFromToSelfSpendsTheAllowance() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        (bool ok,) = transferFrom(address(t), BOB, ALICE, ALICE, 10);
        require(ok && t.balanceOf(ALICE) == 100 && t.allowance(ALICE, BOB) == 20);
    }

    function test_callsWithValueRevert() public {
        ERC20 t = deploy();
        approve(address(t), ALICE, BOB, 30);
        (bool ok,) = send(address(t), ALICE, 1, abi.encodeCall(ERC20.approve, (BOB, 1)));
        require(!ok);
        (ok,) = send(address(t), ALICE, 1, abi.encodeCall(ERC20.transfer, (BOB, 1)));
        require(!ok);
        (ok,) = send(address(t), BOB, 1, abi.encodeCall(ERC20.transferFrom, (ALICE, BOB, 1)));
        require(!ok);
    }

    function test_mutantSpendsAnAllowanceTwice() public {
        vm.prank(ALICE);
        ERC20KeepsAllowance t = new ERC20KeepsAllowance(100);
        approve(address(t), ALICE, BOB, 30);
        (bool ok,) = transferFrom(address(t), BOB, ALICE, BOB, 30);
        require(ok && t.allowance(ALICE, BOB) == 30);
        (ok,) = transferFrom(address(t), BOB, ALICE, BOB, 30);
        require(ok && t.balanceOf(BOB) == 60);
    }

    function test_mutantLetsAnyoneSpend() public {
        vm.prank(ALICE);
        ERC20UncheckedAllowance t = new ERC20UncheckedAllowance(100);
        (bool ok,) = transferFrom(address(t), BOB, ALICE, BOB, 30);
        require(ok && t.balanceOf(BOB) == 30 && t.allowance(ALICE, BOB) == MAX - 29);
    }

    function test_mutantMovesTokensWithoutAnEvent() public {
        vm.prank(ALICE);
        ERC20SilentTransferFrom t = new ERC20SilentTransferFrom(100);
        approve(address(t), ALICE, BOB, 30);
        vm.recordLogs();
        (bool ok,) = transferFrom(address(t), BOB, ALICE, BOB, 30);
        require(ok && t.balanceOf(BOB) == 30 && t.allowance(ALICE, BOB) == 0);
        require(vm.getRecordedLogs().length == 0);
    }
}
