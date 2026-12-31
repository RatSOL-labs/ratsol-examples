# ratsol-examples

Example contracts and specifications for RatSOL.

RatSOL aims to give Solidity smart contracts, including contracts written by AI, a machine-checked proof that they meet their specification. These examples show what it supports, and serve as regression tests for [`ratsol-lean`](https://github.com/RatSOL-labs/ratsol-lean) and [`ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli).

**Website:** [ratsol.dev](https://ratsol.dev) · **Documentation:** [ratsol.dev/docs](https://ratsol.dev/docs)

> **Status:** public beta (0.x), like `ratsol` itself. With `ratsol verify`, the examples are `PROVED` and, with `cvc5`, each of their mutants is `DISPROVED`. They need `ratsol` 0.2.0; `ratsol` 0.1.0 does not support what some of them use.

Please report problems with RatSOL, and with these examples, in the [issues of `ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli/issues/new/choose), except a wrong `PROVED` or a security problem: see [SECURITY.md](SECURITY.md).

## The examples

| Example | What it shows | Mutants |
|---|---|---|
| [Owner](src/Owner.sol) | An access check: only the owner can change the owner | `OwnerBuggy`: no access check |
| [Vault](src/Vault.sol) | A mapping of balances, checked addition, and an invariant over two ghost variables. `withdraw` only debits the ledger and sends no ether | `VaultBuggy`: no balance check. `VaultUncheckedDeposit`: the addition wraps around |
| [Tally](src/Tally.sol) | Internal functions, an early return, and the invariant that the counts add up to the total | `TallyBuggy`: additions are not capped |
| [Token](src/Token.sol) | An ERC-20-style `transfer`, `require` with a message, a constructor that mints, and the invariant that the balances add up to the supply | `TokenBuggy`: a transfer to oneself mints |
| [Range](src/Range.sol) | Packed storage, `if/else`, `assert`, and the invariant `low <= high` | `RangeBuggy`: the range can shrink |
| [Listing](src/Listing.sol) | State variables of many widths: `address`, `uint96`, `uint64`, `uint8`, `bytes4` and `bytes32` | `ListingTruncatedPrice`: the price wraps around. `ListingWrongTag`: the tag is taken from the terms |
| [Position](src/Position.sol) | Signed integers: an `int256`, and two packed `int24` | `PositionBuggy`: a loss is not recorded |
| [ERC20](src/ERC20.sol) | `transfer`, `approve` and `transferFrom`, allowances in a nested mapping, and events | `ERC20KeepsAllowance`: `transferFrom` does not lower the allowance. `ERC20UncheckedAllowance`: it does not check the allowance. `ERC20SilentTransferFrom`: it does not emit `Transfer` |
| [Gate](src/Gate.sol) | Modifiers that check before the body runs, and one whose code runs after it | `GateBuggy`: `pass` lacks a modifier |
| [Budget](src/Budget.sol) | Custom errors, with `revert` and with `require`. The specification says when a call reverts, not with which error | `BudgetBuggy`: a request over the budget spends what is left |
| [CappedCounter](src/CappedCounter.sol) | Inheritance: a base contract and an interface, `override` and `super`, and the invariant `count <= cap` | `CappedCounterBuggy`: the cap is checked before the addition |
| [Quote](src/Quote.sol) | Functions with two return values, which the specification names | `QuoteBuggy`: the second value is wrong at the limit |
| [Sale](src/Sale.sol) | `immutable` variables that the constructor sets, and a `__self` check on `address(this)` | `SaleOversold`: it sells more than the cap |
| [Lending](src/Lending.sol) | Structs: one per user in a mapping, one in a state variable, one as a parameter and one as a return value | `LendingBuggy`: only the new amount is compared with the deposit, not the whole debt |
| [Receiver](src/Receiver.sol) | `receive` and a non-payable `fallback` | `ReceiverBuggy`: `fallback` is payable |

Each example has:

- the contract, in `src/`,
- a specification, in `spec/`,
- one to three mutants, in `src/mutants/`: buggy variants of the contract. The specification must catch the bug of each,
- Foundry tests, in `test/`.

What is proved about each one is described in [`docs/EXAMPLES.md`](https://github.com/RatSOL-labs/ratsol-lean/blob/main/docs/EXAMPLES.md) of `ratsol-lean`.

## Verifying the examples

Install `ratsol` as the [README of `ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli#installation) says, then run it in this directory:

```bash
ratsol verify src/Owner.sol    # one example, which takes less than a minute
ratsol verify                  # every contract with a specification, one after another
```

The second command also lists the contracts without a specification, which are the mutants. With `ratsol` 0.1.0, run it on the examples of that release, `git checkout v0.1.0`. ERC20 and Sale take several minutes each, and Sale needs about 8.4 GB of memory.

To see a counterexample, verify a mutant against the specification of the correct contract. A specification names its contract, so make a copy with the mutant's name:

```bash
sed 's/^spec Owner /spec OwnerBuggy /' spec/Owner.spec > /tmp/OwnerBuggy.spec
ratsol verify src/mutants/OwnerBuggy.sol --spec /tmp/OwnerBuggy.spec
```

## Running the tests

Requires [Foundry](https://getfoundry.sh).

```bash
forge test
```

`foundry.toml` pins the compiler: `solc` 0.8.39, via-IR, optimizer on with 200 runs, EVM version `cancun`. A result of RatSOL applies only to the settings it was made with. The EVM version is not `solc`'s default (osaka), because the semantics RatSOL proves against model the Cancun rules and opcodes.

## Specifications

A specification says, for each public function, when a call reverts (`reverts_if`) and what holds after a call that does not (`ensures`), with `old(...)` for values before the call and `result` for the return value. Several return values have names. Arithmetic is on integers and does not wrap. From `spec/Vault.spec`:

```
function withdraw(uint256 amount) {
  reverts_if msg.value != 0;
  reverts_if balances[msg.sender] < amount;
  ensures balances[msg.sender] == old(balances[msg.sender]) - amount;
  ensures forall (address a) a != msg.sender ==> balances[a] == old(balances[a]);
  update withdrawn = withdrawn + amount;
}
```

Six specifications also have an `invariant`, a property that the deployment must establish and every call must keep:

| Specification | Invariant |
|---|---|
| `spec/Vault.spec` | `sum(balances) + withdrawn == deposited`, where `deposited` and `withdrawn` are `ghost` variables: numbers the specification keeps, and changes with `update` |
| `spec/Tally.spec` | `sum(counts) == total` |
| `spec/Token.spec` | `sum(balanceOf) == totalSupply` |
| `spec/Range.spec` | `low <= high` |
| `spec/Sale.spec` | `__self == address(this)`, `price != 0` and `sold <= cap` |
| `spec/CappedCounter.spec` | `count <= cap` |

The other specifications say nothing about the constructor. The specification of ERC20 also lists the events of each function, with `emits`.

The language is described in [`ratsol-lean`](https://github.com/RatSOL-labs/ratsol-lean#specifications), which keeps a copy of the specifications of Owner, Vault, Tally, Token, Range, Listing, Position and ERC20: after a change to one of them, run `python3 scripts/check_specs.py <path-to-ratsol-examples> --update` there.

## Contributing

Fixes for open issues are welcome: see [CONTRIBUTING.md](CONTRIBUTING.md). Report a wrong `PROVED` or a security problem privately, as [SECURITY.md](SECURITY.md) says.

## License

[Apache License 2.0](LICENSE).
