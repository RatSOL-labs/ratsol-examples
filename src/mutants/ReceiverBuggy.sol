// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: the fallback is payable, so a call with an unknown selector keeps the ether it sends.
contract ReceiverBuggy {
    uint256 public received;
    uint256 public fallbackCalls;

    receive() external payable {
        received += msg.value;
    }

    fallback() external payable {
        fallbackCalls += 1;
    }
}
