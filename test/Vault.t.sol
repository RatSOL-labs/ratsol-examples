// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Vault} from "../src/Vault.sol";
import {VaultBuggy} from "../src/mutants/VaultBuggy.sol";
import {VaultUncheckedDeposit} from "../src/mutants/VaultUncheckedDeposit.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// The same ten scenarios as `lake exe vaultScenarios` in ratsol-lean, which runs them on the Yul
/// semantics. Balances are read and set with vm.load and vm.store at the slot Solidity's storage
/// layout gives `balances[a]`: keccak256(abi.encode(a, 0)), since `balances` is at slot 0.
contract VaultTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);

    function slotOf(address a) internal pure returns (bytes32) {
        return keccak256(abi.encode(a, uint256(0)));
    }

    function balanceOf(address v, address a) internal view returns (uint256) {
        return uint256(vm.load(v, slotOf(a)));
    }

    function setBalance(address v, address a, uint256 x) internal {
        vm.store(v, slotOf(a), bytes32(x));
    }

    function send(address v, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = v.call{value: value}(data);
    }

    function deposit(address v, address from, uint256 value) internal returns (bool ok) {
        (ok,) = send(v, from, value, abi.encodeWithSelector(Vault.deposit.selector));
    }

    function withdraw(address v, address from, uint256 amount) internal returns (bool ok) {
        (ok,) = send(v, from, 0, abi.encodeWithSelector(Vault.withdraw.selector, amount));
    }

    function test_1_depositCredits() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, 2);
        require(deposit(address(v), ALICE, 5));
        require(balanceOf(address(v), ALICE) == 7 && balanceOf(address(v), BOB) == 0);
    }

    function test_2_withdrawDebits() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, 7);
        require(withdraw(address(v), ALICE, 3));
        require(balanceOf(address(v), ALICE) == 4);
    }

    function test_3_withdrawWholeBalance() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, 7);
        require(withdraw(address(v), ALICE, 7));
        require(balanceOf(address(v), ALICE) == 0);
    }

    function test_4_withdrawTooMuchReverts() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, 7);
        require(!withdraw(address(v), ALICE, 8));
        require(balanceOf(address(v), ALICE) == 7);
    }

    function test_5_withdrawKeepsOtherBalances() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, 7);
        setBalance(address(v), BOB, 9);
        require(withdraw(address(v), ALICE, 3));
        require(balanceOf(address(v), ALICE) == 4 && balanceOf(address(v), BOB) == 9);
    }

    function test_6_withdrawWithValueReverts() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, 7);
        (bool ok,) = send(address(v), ALICE, 1, abi.encodeWithSelector(Vault.withdraw.selector, 3));
        require(!ok && balanceOf(address(v), ALICE) == 7);
    }

    function test_7_getter() public {
        Vault v = new Vault();
        setBalance(address(v), BOB, 9);
        (bool ok, bytes memory ret) = send(address(v), ALICE, 0, abi.encodeWithSelector(v.balances.selector, BOB));
        require(ok && abi.decode(ret, (uint256)) == 9);
    }

    function test_8_depositOverflowPanics() public {
        Vault v = new Vault();
        setBalance(address(v), ALICE, type(uint256).max);
        (bool ok, bytes memory ret) = send(address(v), ALICE, 1, abi.encodeWithSelector(Vault.deposit.selector));
        require(!ok && keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", 0x11)));
        require(balanceOf(address(v), ALICE) == type(uint256).max);
    }

    function test_9_mutantWithdrawTooMuchWraps() public {
        VaultBuggy v = new VaultBuggy();
        setBalance(address(v), ALICE, 7);
        require(withdraw(address(v), ALICE, 8));
        require(balanceOf(address(v), ALICE) == type(uint256).max);
    }

    function test_10_mutantDepositOverflowWraps() public {
        VaultUncheckedDeposit v = new VaultUncheckedDeposit();
        setBalance(address(v), ALICE, type(uint256).max);
        require(deposit(address(v), ALICE, 2));
        require(balanceOf(address(v), ALICE) == 1);
    }
}
