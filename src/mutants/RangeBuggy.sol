// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Mutant of `Range`: the `else` branch of `include` does not check `x > high`, so including a value
/// inside the range lowers `high` and the range shrinks.
contract RangeBuggy {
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
        } else {
            high = x;
        }
        assert(low <= high);
    }

    function setFrozen(bool f) external {
        require(msg.sender == keeper, "not keeper");
        frozen = f;
    }
}
