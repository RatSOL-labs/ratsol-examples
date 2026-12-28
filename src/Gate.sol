// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Modifiers that check before the function's body runs, and one, `counted`, whose code runs after it.
/// `keeper` and `open` are packed in slot 0; `passes` is slot 1.
contract Gate {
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

    function pass() external whenOpen counted returns (uint256 number) {
        number = passes;
    }
}
