// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Token} from "../src/Token.sol";
import {TokenBuggy} from "../src/mutants/TokenBuggy.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// The same twelve scenarios as `lake exe tokenScenarios` in ratsol-lean, which runs them on the Yul
/// semantics. Balances are read and set with vm.load and vm.store at the slot Solidity's storage
/// layout gives `balanceOf[a]`: keccak256(abi.encode(a, 0)); `totalSupply` is slot 1. In scenarios 1
/// to 10 each token is deployed with a supply of 0, so the scenarios start from the storage they set.
/// Scenarios 11 and 12 check the constructor, which ratsol-lean runs from the creation code: ALICE
/// deploys a token with a supply of 100.
contract TokenTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);
    address constant CAROL = address(0xCA201);

    function slotOf(address a) internal pure returns (bytes32) {
        return keccak256(abi.encode(a, uint256(0)));
    }

    function balanceOf(address t, address a) internal view returns (uint256) {
        return uint256(vm.load(t, slotOf(a)));
    }

    function setBalance(address t, address a, uint256 x) internal {
        vm.store(t, slotOf(a), bytes32(x));
    }

    function send(address t, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = t.call{value: value}(data);
    }

    function transfer(address t, address from, address to, uint256 amount)
        internal
        returns (bool ok, bytes memory ret)
    {
        (ok, ret) = send(t, from, 0, abi.encodeWithSelector(Token.transfer.selector, to, amount));
    }

    function test_1_transferMoves() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 10);
        setBalance(address(t), BOB, 3);
        (bool ok, bytes memory ret) = transfer(address(t), ALICE, BOB, 4);
        require(ok && keccak256(ret) == keccak256(abi.encode(true)));
        require(balanceOf(address(t), ALICE) == 6 && balanceOf(address(t), BOB) == 7);
    }

    function test_2_transferWholeBalance() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 10);
        (bool ok,) = transfer(address(t), ALICE, BOB, 10);
        require(ok);
        require(balanceOf(address(t), ALICE) == 0 && balanceOf(address(t), BOB) == 10);
    }

    function test_3_insufficientBalanceReverts() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 3);
        (bool ok, bytes memory ret) = transfer(address(t), ALICE, BOB, 4);
        require(!ok);
        require(keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", "insufficient balance")));
        require(balanceOf(address(t), ALICE) == 3 && balanceOf(address(t), BOB) == 0);
    }

    function test_4_transferToSelfKeepsBalance() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 10);
        (bool ok,) = transfer(address(t), ALICE, ALICE, 4);
        require(ok);
        require(balanceOf(address(t), ALICE) == 10);
    }

    function test_5_transferKeepsOthers() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 10);
        setBalance(address(t), CAROL, 5);
        vm.store(address(t), bytes32(uint256(1)), bytes32(uint256(100)));
        (bool ok,) = transfer(address(t), ALICE, BOB, 4);
        require(ok);
        require(balanceOf(address(t), CAROL) == 5 && t.totalSupply() == 100);
    }

    function test_6_receiverOverflowPanics() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 1);
        setBalance(address(t), BOB, type(uint256).max);
        (bool ok, bytes memory ret) = transfer(address(t), ALICE, BOB, 1);
        require(!ok);
        require(keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11)));
        require(balanceOf(address(t), ALICE) == 1);
    }

    function test_7_transferWithValueReverts() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 10);
        (bool ok,) = send(address(t), ALICE, 1, abi.encodeWithSelector(Token.transfer.selector, BOB, 4));
        require(!ok);
        require(balanceOf(address(t), ALICE) == 10);
    }

    function test_8_dirtyAddressReverts() public {
        Token t = new Token(0);
        setBalance(address(t), ALICE, 10);
        uint256 dirty = (uint256(1) << 160) | uint256(uint160(BOB));
        (bool ok,) = send(address(t), ALICE, 0, abi.encodeWithSelector(Token.transfer.selector, dirty, 4));
        require(!ok);
        require(balanceOf(address(t), ALICE) == 10);
    }

    function test_9_getters() public {
        Token t = new Token(0);
        setBalance(address(t), BOB, 9);
        vm.store(address(t), bytes32(uint256(1)), bytes32(uint256(100)));
        vm.prank(ALICE);
        require(t.balanceOf(BOB) == 9);
        vm.prank(ALICE);
        require(t.totalSupply() == 100);
    }

    function test_10_mutantSelfTransferMints() public {
        TokenBuggy t = new TokenBuggy(0);
        setBalance(address(t), ALICE, 10);
        (bool ok,) = transfer(address(t), ALICE, ALICE, 4);
        require(ok);
        require(balanceOf(address(t), ALICE) == 14);
    }

    function test_11_constructorMints() public {
        vm.prank(ALICE);
        Token t = new Token(100);
        require(keccak256(address(t).code) == keccak256(type(Token).runtimeCode));
        require(t.totalSupply() == 100 && t.balanceOf(ALICE) == 100);
    }

    function test_12_transferAfterDeployment() public {
        vm.prank(ALICE);
        Token t = new Token(100);
        (bool ok, bytes memory ret) = transfer(address(t), ALICE, BOB, 30);
        require(ok && abi.decode(ret, (bool)));
        require(balanceOf(address(t), ALICE) == 70 && balanceOf(address(t), BOB) == 30 && t.totalSupply() == 100);
    }
}
