# ratsol-examples

Example contracts and specifications for Ratsol.

Ratsol aims to give Solidity smart contracts, including contracts written by AI, a machine-checked proof that they meet their specification. These examples define the first supported subset and serve as regression tests for [`ratsol-lean`](https://github.com/RatSOL-labs/ratsol-lean) and [`ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli).

> **Status:** public beta (0.x), like `ratsol` itself. The Owner, Receiver, Vault, Tally, Token, Range, Listing, Position and ERC20 examples have their contract, at least one mutant, and Foundry tests; the proofs of all but Receiver live in [`ratsol-lean`](https://github.com/RatSOL-labs/ratsol-lean). The same eight examples also have a specification (`spec/`), written in the first version of Ratsol's specification language; `ratsol-lean` proves that each contract meets its specification, and shows that each mutant does not: by a proof or, for the mutants of Position and ERC20, by replaying a call that breaks the specification. The specifications of Vault, Tally, Token and Range have an invariant, and `ratsol-lean` also proves that each of these contracts' deployments establishes it. With `ratsol verify` from [`ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli), the eight examples with a specification are `PROVED` and, with `cvc5`, each mutant of a specified contract is `DISPROVED`. ERC20 and its mutants take several minutes each.

Please report problems with Ratsol, and with these examples, in the [issues of `ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli/issues/new/choose).

## What an example has

- the contract,
- a specification, except Receiver, since a specification cannot describe `receive` and `fallback` yet,
- one or two mutants, buggy variants of the contract; the specification must catch the bug of each,
- Foundry tests.

## Running the tests

Requires [Foundry](https://getfoundry.sh). `foundry.toml` pins the compiler: `solc` 0.8.39, via-IR, optimizer on with 200 runs, `evmVersion` cancun. Ratsol's results apply only to these exact settings. The EVM version is not `solc`'s default (osaka) because the semantics Ratsol proves against model the Cancun rules and opcodes.

```bash
forge test
```

## Verifying the examples

Install `ratsol` as the [README of `ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli#installation) says, then run it in this directory:

```bash
ratsol verify src/Owner.sol    # one example, which takes less than a minute
ratsol verify                  # every contract with a specification, one after another
```

The second command also lists the contracts without a specification, which are Receiver and the mutants.

## Current examples

| Example | Contract | Mutant | Tests | Proof |
|---|---|---|---|---|
| Owner | `src/Owner.sol` | `src/mutants/OwnerBuggy.sol` (no access check) | `test/Owner.t.sol`: 9 scenarios, two of them of the constructor, the same ones `ratsol-lean` runs on the Yul semantics | Only the owner can change the owner, the getter returns the stored owner and changes nothing, and calls with a value, a dirty address, short calldata or an unknown selector revert, over the whole runtime dispatcher with symbolic storage, caller and argument, in `ratsol-lean` (`test/RatsolTest/Owner/Dispatcher.lean`); for any deployer, the constructor deploys exactly `solc`'s runtime bytecode, makes the deployer the owner and leaves every other slot 0, and reverts with a value (`Constructor.lean`) |
| Receiver | `src/Receiver.sol` (`receive` and a non-payable `fallback`) | `src/mutants/ReceiverBuggy.sol` (payable `fallback`) | `test/Receiver.t.sol`: 8 scenarios, the same ones `ratsol-lean` runs on the Yul semantics | None yet. It exists to test the semantics: `solc` puts `receive` and `fallback` after a selector `switch` without `default` |
| Vault | `src/Vault.sol` (`mapping(address => uint256)` ledger: `deposit` with checked addition, and `withdraw`, which does not send ether back) | `src/mutants/VaultBuggy.sol` (no balance check, the subtraction wraps around); `src/mutants/VaultUncheckedDeposit.sol` (unchecked deposit, the addition wraps around) | `test/Vault.t.sol`: 10 scenarios, the same ones `ratsol-lean` runs on the Yul semantics | Withdrawing more than the balance reverts; a deposit adds `msg.value`, or reverts with `Panic(0x11)` when the balance would overflow; both leave other users' balances unchanged (assuming keccak256 is collision-free); the getter returns the stored balance, changes nothing and reverts with a value, and short calldata or an unknown selector reverts, in `ratsol-lean` (`test/RatsolTest/Vault/Withdraw.lean`, `Deposit.lean`, `Getter.lean`, `Calldata.lean`); for any deployer, the deployment deploys exactly `solc`'s runtime bytecode and leaves the storage empty, so the balances are what was deposited and not withdrawn (the invariant of `spec/Vault.spec`), and reverts with a value (`Constructor.lean`) |
| Tally | `src/Tally.sol` (a count per address and a total, each addition capped; internal functions that stay Yul functions, one with an early return) | `src/mutants/TallyBuggy.sol` (`_min` returns the larger value, so additions are not capped) | `test/Tally.t.sol`: 12 scenarios, three of them of the constructor, the same ones `ratsol-lean` runs on the Yul semantics | An addition credits `min(x, cap)` to the caller's count and to the total, an overflow of either reverts with `Panic(0x11)`, and other users' counts are unchanged (assuming keccak256 is collision-free); the three getters return the stored values, change nothing and revert with a value, and short calldata or an unknown selector reverts, in `ratsol-lean` (`test/RatsolTest/Tally/Add.lean`, `Getters.lean`, `Calldata.lean`); for any deployer and any `cap`, the constructor deploys exactly `solc`'s runtime bytecode, stores `cap` and leaves every other slot 0, so the counts add up to the total (the invariant of `spec/Tally.spec`, assuming keccak256 is collision-free), and reverts with a value (`Constructor.lean`) |
| Token | `src/Token.sol` (ERC-20-style: `balanceOf` mapping, `totalSupply`, a constructor that mints the supply to the deployer, and `transfer` with `require` and a message, checked subtraction and checked addition; no events, no allowances) | `src/mutants/TokenBuggy.sol` (reads both balances before writing either, so a transfer to oneself mints) | `test/Token.t.sol`: 12 scenarios, two of them of the constructor, the same ones `ratsol-lean` runs on the Yul semantics | A transfer with enough balance moves the amount and returns `true`; a transfer to oneself keeps the balance and every other slot; other balances and `totalSupply` are unchanged (assuming keccak256 is collision-free); too little balance reverts with `Error("insufficient balance")` and a receiver overflow with `Panic(0x11)`; value and a dirty address revert; the getters return the stored values, change nothing and revert with a value, and short calldata or an unknown selector reverts, in `ratsol-lean` (`test/RatsolTest/Token/Transfer.lean`, `Getters.lean`, `Calldata.lean`); for any deployer and any supply, the constructor deploys exactly `solc`'s runtime bytecode, puts the supply in `totalSupply` and the deployer's balance and leaves every other slot 0, and reverts with a value (`Constructor.lean`) |
| Range | `src/Range.sol` (two `uint128` packed in slot 0, an `address` and a `bool` packed in slot 1; `include` takes an `if/else` and checks `low <= high` with `assert`; `setFrozen` writes the `bool` next to the `address`) | `src/mutants/RangeBuggy.sol` (the `else` branch does not compare with `high`, so the range can shrink) | `test/Range.t.sol`: 13 scenarios, one of them of the constructor, the same ones `ratsol-lean` runs on the Yul semantics | `include` writes `low` below the range, `high` above it and nothing inside it; the field written holds the new value and the other field of the slot keeps its value; `include` keeps `low <= high`; the `assert` fails, with `Panic(0x01)`, only from storage that already has `low > high`; a frozen range reverts with `Error("frozen")`; only the keeper sets `frozen`, which keeps `keeper`, and anyone else reverts with `Error("not keeper")`; a dirty `uint128` or `bool` and a value revert; the four getters return their fields, change nothing and revert with a value, and short calldata or an unknown selector reverts, in `ratsol-lean` (`test/RatsolTest/Range/Include.lean`, `SetFrozen.lean`, `Getters.lean`, `Calldata.lean`); for any deployer and any `uint128` `start`, the constructor deploys exactly `solc`'s runtime bytecode, sets `low` and `high` to `start` and the deployer as `keeper` with `frozen` clear and leaves every other slot 0, so `low <= high` (the invariant of `spec/Range.spec`), and reverts with a value or a `start` that is not a `uint128` (`Constructor.lean`) |
| Listing | `src/Listing.sol` (state variables of several widths: an `address` and a `uint96` fill slot 0, a `uint64`, a `uint8` and a `bytes4` share slot 1, a `bytes32` fills slot 2; `raise` adds to the `uint96` with a check, `extend` writes two fields of slot 1 at once, `describe` writes the `bytes4` and the `bytes32`) | `src/mutants/ListingTruncatedPrice.sol` (the sum is truncated to `uint96`, so the price wraps around); `src/mutants/ListingWrongTag.sol` (the tag is taken from the terms) | `test/Listing.t.sol`: 16 scenarios, one of them of the constructor, the same ones `ratsol-lean` runs on the Yul semantics | Each function meets its specification, which says for every call which fields change, to what, and that the others keep their value, in `ratsol-lean` (`test/RatsolTest/Listing/VC.lean`); neither mutant does (`Mutants.lean`) |
| Position | `src/Position.sol` (a signed profit or loss, an `int256`, and two `int24` packed with an `address`; checked signed addition and subtraction, and a signed comparison) | `src/mutants/PositionBuggy.sol` (`settle` skips the addition unless `delta > 0`, so a loss is not recorded) | `test/Position.t.sol`: 14 tests, with negative arguments and both ends of each type | The contract meets `spec/Position.spec`, by Ratsol's automation alone, in `ratsol-lean` (`test/RatsolTest/Position/VC.lean`): `settle`, `charge` and `shift` add and subtract exactly and revert exactly when the result does not fit its signed type; `moveTick` reverts exactly below `lower`; only the keeper settles and charges; and each write to the packed slot keeps the other fields |
| ERC20 | `src/ERC20.sol` (an ERC-20 token: `transfer`, `approve`, `transferFrom` with an allowance that is unlimited at `type(uint256).max`, and the `Transfer` and `Approval` events) | `src/mutants/ERC20KeepsAllowance.sol` (`transferFrom` does not lower the allowance); `src/mutants/ERC20UncheckedAllowance.sol` (`transferFrom` does not check the allowance, the subtraction wraps around) | `test/ERC20.t.sol`: 16 tests, which also check the events | The contract meets `spec/ERC20.spec`, by Ratsol's automation alone, in `ratsol-lean` (`test/RatsolTest/ERC20/VC.lean`): `approve` sets one allowance; `transfer` and `transferFrom` move the amount, and revert exactly when the balance is too small, the receiver's balance would overflow or, for `transferFrom`, the allowance is too small; `transferFrom` lowers the caller's allowance, unless it is unlimited; and no other balance or allowance changes (assuming keccak256 is collision-free) |

## Specifications

`spec/<Contract>.spec` says, for each public function, when a call reverts (`reverts_if`) and what
holds after a call that does not (`ensures`), with `old(...)` for values before the call and
`result` for the return value. Arithmetic in a specification is on integers and does not wrap; an
`intN` is the integer it stands for, negative or not. An
`invariant` states a property of the contract's state that every call must keep, and `sum(m)` adds
up the values of the mapping `m` over every address. A `ghost` variable is a number the
specification keeps besides the contract's state: each function's `update` gives its value after the
call, and only invariants and updates read it. The language is described in
[`ratsol-lean`](https://github.com/RatSOL-labs/ratsol-lean)'s README.

```
function withdraw(uint256 amount) {
  reverts_if msg.value != 0;
  reverts_if balances[msg.sender] < amount;
  ensures balances[msg.sender] == old(balances[msg.sender]) - amount;
  ensures forall (address a) a != msg.sender ==> balances[a] == old(balances[a]);
  update withdrawn = withdrawn + amount;
}
```

`ratsol-lean` keeps a copy of each file (`scripts/check_specs.py` checks it is the same, byte for
byte), translates it into one Lean statement per function, and proves the results below, except that
for the mutants of Position and ERC20 it replays a call that breaks the specification:

| Specification | Met by | Not met by |
|---|---|---|
| `spec/Owner.spec` | `Owner` | `OwnerBuggy` |
| `spec/Vault.spec` | `Vault` | `VaultBuggy`, `VaultUncheckedDeposit` |
| `spec/Tally.spec` | `Tally` | `TallyBuggy` |
| `spec/Token.spec` | `Token` | `TokenBuggy` |
| `spec/Range.spec` | `Range` | `RangeBuggy` |
| `spec/Listing.spec` | `Listing` | `ListingTruncatedPrice`, `ListingWrongTag` |
| `spec/Position.spec` | `Position` | `PositionBuggy` |
| `spec/ERC20.spec` | `ERC20` | `ERC20KeepsAllowance`, `ERC20UncheckedAllowance` |

For Vault, Tally, Token and ERC20, whose storage has a mapping, both results assume that keccak256 gives
different keys different slots, as the other proofs about them do. The statements of a
specification cover the deployed code, not the constructor. The specifications of Tally and Token
also have an invariant, that the counts add up to the total (`sum(counts) == total`) and that the
balances add up to the total supply (`sum(balanceOf) == totalSupply`): each function's statement
assumes it before the call and asks for it after, and a separate theorem in `ratsol-lean` proves
that the constructor establishes it. Vault's specification has two ghost variables, `deposited` and
`withdrawn`, which grow by what `deposit` and `withdraw` move, and the invariant that the balances
are what was deposited and not withdrawn (`sum(balances) + withdrawn == deposited`). Each function's
statement assumes it and asks for it after, with the ghost variables' values before and after the
call, and `ratsol-lean` proves that the deployment, which leaves every balance at 0, establishes it
with both ghost variables at 0. Range's specification has the invariant `low <= high`, which its
`include` needs: from a storage that breaks it, the `assert` can fail. The deployment starts the
range at `[start, start]`, and `ratsol-lean` proves that it establishes the invariant.

`ratsol verify` proves both parts on its own, that every function keeps the invariant and that the
deployment establishes it, and reports `PROVED` only if both are proved. A constructor that breaks
the invariant is `UNKNOWN`.

The specification of ERC20 reads single allowances, `allowance[from][msg.sender]`. It has no
invariant, so it says nothing about the constructor, and it cannot say which events a call emits: a
contract that emits a wrong event, or none, meets it too. The Foundry tests check the events.

## Layout

| Path | Purpose |
|---|---|
| `src/` | Correct contracts |
| `src/mutants/` | Intentionally buggy variants (negative tests) |
| `spec/` | Specifications, one per contract (see above) |
| `test/` | Foundry tests |
