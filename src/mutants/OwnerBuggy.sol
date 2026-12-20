// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: missing access check, anyone can change the owner.
contract OwnerBuggy {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    function setOwner(address newOwner) external {
        owner = newOwner;
    }
}
