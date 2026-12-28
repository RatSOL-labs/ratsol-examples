// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Reverts with custom errors: one with `revert`, one with `require`. A specification says when a call
/// reverts, not with which data.
contract Budget {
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
        require(amount <= left, OverBudget(amount, left));
        left -= amount;
    }
}
