// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// A minimal ERC-20-style token: balances, total supply and `transfer`.
/// No events, `approve` or `transferFrom` in this first version: events are outside Ratsol's first
/// supported subset, and allowances are a nested mapping.
contract Token {
    mapping(address => uint256) public balanceOf;
    uint256 public totalSupply;

    constructor(uint256 supply) {
        totalSupply = supply;
        balanceOf[msg.sender] = supply;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}
