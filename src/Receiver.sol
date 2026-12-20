// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Plain ether transfers go to receive(); calls that match no function go to fallback().
contract Receiver {
    uint256 public received;
    uint256 public fallbackCalls;

    receive() external payable {
        received += msg.value;
    }

    fallback() external {
        fallbackCalls += 1;
    }
}
