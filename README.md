# ratsol-examples

Example contracts and specifications for Ratsol.

Ratsol aims to give Solidity smart contracts, including contracts written by AI, a machine-checked proof that they meet their specification. These examples define the first supported subset and serve as regression tests for [`ratsol-lean`](https://github.com/RatSOL-labs/ratsol-lean) and [`ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli).

> **Status:** early design. Specifications use a draft syntax that is not final.

## Planned examples

1. **Owner:** only the owner can change the owner.
2. **Vault:** deposit and withdrawal keep accounting consistent.
3. **ERC-20 transfer:** balances are conserved (without events in the first version).

Each example comes with:

- the contract,
- its specification,
- notes on the supported language subset and the pinned `solc` version and options,
- the expected proof obligations,
- intentionally buggy variants that must produce counterexamples,
- Foundry tests.

## Layout

| Path | Purpose |
|---|---|
| `src/` | Correct contracts |
| `src/mutants/` | Intentionally buggy variants (negative tests) |
| `spec/` | Specifications |
| `test/` | Foundry tests |
