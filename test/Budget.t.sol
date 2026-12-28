// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Budget} from "../src/Budget.sol";
import {BudgetBuggy} from "../src/mutants/BudgetBuggy.sol";

interface Vm {
    function prank(address) external;
}

contract BudgetTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant BOB = address(0xB0B);

    function test_1_ownerSpends() public {
        Budget b = new Budget(10);
        b.spend(4);
        require(b.left() == 6 && b.owner() == address(this));
    }

    function test_2_overBudgetReverts() public {
        Budget b = new Budget(10);
        (bool ok, bytes memory ret) = address(b).call(abi.encodeCall(b.spend, (11)));
        require(!ok && b.left() == 10);
        require(keccak256(ret) == keccak256(abi.encodeWithSelector(Budget.OverBudget.selector, 11, 10)));
    }

    function test_3_notOwnerReverts() public {
        Budget b = new Budget(10);
        vm.prank(BOB);
        (bool ok, bytes memory ret) = address(b).call(abi.encodeCall(b.spend, (1)));
        require(!ok && b.left() == 10);
        require(keccak256(ret) == keccak256(abi.encodeWithSelector(Budget.NotOwner.selector, BOB)));
    }

    function test_4_mutantSpendsWhatIsLeft() public {
        BudgetBuggy b = new BudgetBuggy(10);
        b.spend(11);
        require(b.left() == 0);
    }
}
