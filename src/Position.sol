// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// The profit or loss of a position and the tick it follows, both of which can be negative. `pnl` is an
/// `int256` in slot 0; `tick` and its lower limit `lower` are two `int24` packed with the `keeper`
/// address in slot 1.
/// `settle` and `charge` are a checked signed addition and subtraction on the whole word, and `shift`
/// is a checked addition on `int24`; `moveTick` compares two `int24`.
contract Position {
    int256 public pnl;
    int24 public tick;
    int24 public lower;
    address public keeper;

    constructor() {
        keeper = msg.sender;
    }

    function settle(int256 delta) external {
        require(msg.sender == keeper, "not keeper");
        pnl += delta;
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
