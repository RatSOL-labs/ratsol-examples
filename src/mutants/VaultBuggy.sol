// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: missing balance check. The unchecked subtraction wraps around, so withdrawing more than the
// balance succeeds and leaves a huge balance.
contract VaultBuggy {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) external {
        unchecked {
            balances[msg.sender] -= amount;
        }
    }
}
