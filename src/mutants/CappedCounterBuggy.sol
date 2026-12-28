// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Counter, ICapped} from "../CappedCounter.sol";

// Bug: the cap is checked before the inherited `add` runs, so one call can go over it.
contract CappedCounterBuggy is Counter, ICapped {
    uint256 public override cap;

    constructor(uint256 cap_) {
        cap = cap_;
    }

    function add(uint256 n) public override {
        require(count <= cap, "over the cap");
        super.add(n);
    }
}
