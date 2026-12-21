// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// The smallest and the largest value included so far, as two `uint128` packed in slot 0, and a
/// `frozen` flag packed with the `keeper` address in slot 1.
/// `include` takes an if/else branch, then checks `low <= high` with `assert`. The check can fail only
/// if storage already breaks that invariant, which neither the constructor nor `include` does.
contract Range {
    uint128 public low;
    uint128 public high;
    address public keeper;
    bool public frozen;

    constructor(uint128 start) {
        low = start;
        high = start;
        keeper = msg.sender;
    }

    function include(uint128 x) external {
        require(!frozen, "frozen");
        if (x < low) {
            low = x;
        } else if (x > high) {
            high = x;
        }
        assert(low <= high);
    }

    function setFrozen(bool f) external {
        require(msg.sender == keeper, "not keeper");
        frozen = f;
    }
}
