// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: `pass` lacks the modifier `whenOpen`, so it works while the gate is closed.
contract GateBuggy {
    address public keeper;
    bool public open;
    uint256 public passes;

    modifier onlyKeeper() {
        require(msg.sender == keeper, "not keeper");
        _;
    }

    modifier whenOpen() {
        require(open, "closed");
        _;
    }

    modifier counted() {
        _;
        passes += 1;
    }

    constructor() {
        keeper = msg.sender;
    }

    function setOpen(bool to) external onlyKeeper {
        open = to;
    }

    function pass() external counted returns (uint256 number) {
        number = passes;
    }
}
