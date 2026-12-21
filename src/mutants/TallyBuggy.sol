// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: `_min` returns the larger value, so an addition is not capped.
contract TallyBuggy {
    mapping(address => uint256) public counts;
    uint256 public total;
    uint256 public cap;

    constructor(uint256 cap_) {
        cap = cap_;
    }

    function add(uint256 x) external {
        _credit(msg.sender, _min(x, cap));
    }

    function _credit(address a, uint256 x) internal {
        counts[a] += x;
        total += x;
    }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a > b) return a;
        return b;
    }
}
