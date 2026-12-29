// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// A sale of units at a fixed price in wei, up to a cap. The constructor sets the cap, the price and
/// the seller for good: they are immutable, so they are a part of the deployed code.
/// `__self` is the address the contract was deployed at. A proxy that runs this code with
/// `delegatecall` has another address, so `close` reverts there.
/// Only `close` has this check, to show the pattern. `buy` does not need it: under `delegatecall` it
/// changes the storage of the caller, not of this contract, and the ETH stays with the caller.
contract Sale {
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
        require(amount <= cap - sold, "sold out");
        require(msg.value == amount * price, "wrong value");
        sold += amount;
    }

    function close() external notDelegated {
        if (msg.sender != seller) revert NotSeller();
        closed = true;
    }
}
