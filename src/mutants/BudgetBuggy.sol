// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: a request over the budget spends what is left, where it should revert with `OverBudget`.
contract BudgetBuggy {
    error NotOwner(address caller);
    error OverBudget(uint256 requested, uint256 available);

    address public owner;
    uint256 public left;

    constructor(uint256 budget) {
        owner = msg.sender;
        left = budget;
    }

    function spend(uint256 amount) external {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        if (amount > left) amount = left;
        left -= amount;
    }
}
