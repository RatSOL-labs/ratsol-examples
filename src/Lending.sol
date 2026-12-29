// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Positions of a lending market, in structs: each user's in a mapping, the limits of the market in a
/// state variable. A `Position` takes two slots: `amount` and `debt` share the first one.
contract Lending {
    struct Position {
        uint128 amount;
        uint128 debt;
        uint64 lastUpdate;
    }

    struct Limits {
        uint128 maxDebt;
        bool paused;
        address keeper;
    }

    mapping(address => Position) public positions;
    Limits public limits;
    uint64 public epoch;

    constructor(uint128 maxDebt) {
        limits = Limits({maxDebt: maxDebt, paused: false, keeper: msg.sender});
    }

    function setLimits(Limits calldata newLimits) external {
        require(msg.sender == limits.keeper, "not keeper");
        limits = newLimits;
    }

    function advance() external {
        epoch += 1;
    }

    function deposit(uint128 amount) external {
        Position storage p = positions[msg.sender];
        p.amount += amount;
        p.lastUpdate = epoch;
    }

    function borrow(uint128 amount) external {
        require(!limits.paused, "paused");
        Position storage p = positions[msg.sender];
        uint128 debt = p.debt + amount;
        require(debt <= p.amount && debt <= limits.maxDebt, "too much debt");
        p.debt = debt;
        p.lastUpdate = epoch;
    }

    function close() external {
        require(positions[msg.sender].debt == 0, "debt");
        delete positions[msg.sender];
    }

    function positionOf(address user) external view returns (Position memory) {
        return positions[user];
    }
}
