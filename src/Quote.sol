// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Functions that return several values. `quote` says what an amount is worth, and whether the limit
/// capped it. `limit` and `rate` are packed in slot 0.
contract Quote {
    uint128 public limit;
    uint64 public rate;

    constructor(uint128 limit_, uint64 rate_) {
        limit = limit_;
        rate = rate_;
    }

    function terms() external view returns (uint128, uint64) {
        return (limit, rate);
    }

    function quote(uint256 amountIn) external view returns (uint256 amountOut, bool capped) {
        capped = amountIn > limit;
        amountOut = (capped ? limit : amountIn) * rate;
    }
}
