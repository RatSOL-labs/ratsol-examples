// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.26;

/// A ledger of deposits per address, stored in a mapping.
/// `withdraw` only debits the ledger: sending ether back needs an external call, which is outside
/// Ratsol's first supported subset. Ether deposited here therefore stays in the contract.
contract Vault {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw(uint256 amount) external {
        require(balances[msg.sender] >= amount);
        unchecked {
            balances[msg.sender] -= amount;
        }
    }
}
