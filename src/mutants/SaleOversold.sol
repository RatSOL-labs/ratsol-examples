// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Mutant of `Sale`: `buy` compares the amount with the whole cap, not with what is left of it.
contract SaleOversold {
    address private immutable __self = address(this);
    address public immutable seller;
    uint128 public immutable cap;
    uint96 public immutable price;

    uint256 public sold;
    bool public closed;

    error Delegated();
    error NotSeller();

    modifier notDelegated() {
        if (address(this) != __self) revert Delegated();
        _;
    }

    constructor(uint128 cap_, uint96 price_) {
        require(price_ != 0, "no price");
        seller = msg.sender;
        cap = cap_;
        price = price_;
    }

    function buy(uint256 amount) external payable {
        require(!closed, "closed");
        require(amount <= cap, "sold out");
        require(msg.value == amount * price, "wrong value");
        sold += amount;
    }

    function close() external notDelegated {
        if (msg.sender != seller) revert NotSeller();
        closed = true;
    }
}
