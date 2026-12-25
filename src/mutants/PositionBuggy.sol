// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Mutant of `Position`: `settle` only adds a positive `delta`, so a loss is not recorded.
contract PositionBuggy {
    int256 public pnl;
    int24 public tick;
    int24 public lower;
    address public keeper;

    constructor() {
        keeper = msg.sender;
    }

    function settle(int256 delta) external {
        require(msg.sender == keeper, "not keeper");
        if (delta > 0) pnl += delta;
    }

    function charge(int256 fee) external {
        require(msg.sender == keeper, "not keeper");
        pnl -= fee;
    }

    function moveTick(int24 to) external {
        require(to >= lower, "below lower");
        tick = to;
    }

    function shift(int24 by) external {
        tick += by;
    }
}
