// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

abstract contract Counter {
    uint256 public count;

    function add(uint256 n) public virtual {
        count += n;
    }
}

interface ICapped {
    function cap() external view returns (uint256);
}

/// Inherits `count` and its getter, and overrides `add` with a version that calls the inherited one.
/// The storage layout starts with the base contract: slot 0 is `count`, slot 1 is `cap`.
contract CappedCounter is Counter, ICapped {
    uint256 public override cap;

    constructor(uint256 cap_) {
        cap = cap_;
    }

    function add(uint256 n) public override {
        super.add(n);
        require(count <= cap, "over the cap");
    }
}
