// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

// Bug: the deposit is unchecked. An addition that overflows wraps the balance around instead of
// reverting with a panic, so a deposit can lower the balance.
contract VaultUncheckedDeposit {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        unchecked {
            balances[msg.sender] += msg.value;
        }
    }

    function withdraw(uint256 amount) external {
        require(balances[msg.sender] >= amount);
        unchecked {
            balances[msg.sender] -= amount;
        }
    }
}
