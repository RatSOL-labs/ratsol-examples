// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Mutant of `Token`: `transfer` reads both balances before writing either. A transfer to oneself
/// then writes the receiver's stale balance last, so the caller's balance grows by `amount`.
contract TokenBuggy {
    mapping(address => uint256) public balanceOf;
    uint256 public totalSupply;

    constructor(uint256 supply) {
        totalSupply = supply;
        balanceOf[msg.sender] = supply;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        uint256 fromBalance = balanceOf[msg.sender];
        uint256 toBalance = balanceOf[to];
        require(fromBalance >= amount, "insufficient balance");
        balanceOf[msg.sender] = fromBalance - amount;
        balanceOf[to] = toBalance + amount;
        return true;
    }
}
