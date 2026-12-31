# Contributing to ratsol-examples

Contributions to RatSOL fix problems. **Read the [contribution guide](https://github.com/RatSOL-labs/ratsol-cli/blob/main/CONTRIBUTING.md) first**: it says which issues you can take, what a pull request needs, and how the review goes. The issues of this repository are [in `ratsol-cli`](https://github.com/RatSOL-labs/ratsol-cli/issues). Report a wrong `PROVED` or a security problem [privately](SECURITY.md).

This page has only what is different here.

## What to fix here

Mistakes in the contracts, the specifications, the tests and the README. The mutants in `src/mutants/` have a bug on purpose, which the README names: do not fix it. New examples are not open for pull requests. To propose a contract for the [Explore page](https://ratsol.dev/explore), use its link, which opens an issue here.

## Testing

```bash
forge test
ratsol verify src/Owner.sol
```

- `forge test` needs [Foundry](https://getfoundry.sh), and must pass.
- Run `ratsol verify` on every example you changed: it must be `PROVED`. Use the released version of `ratsol`. Sale needs about 8.4 GB of memory.
- Its mutants must still be `DISPROVED`. [Verifying the examples](README.md#verifying-the-examples) shows how to run one.
- A change to a contract must keep the contract, its specification, its mutants and its Foundry tests in step.

These files are also the tests of `ratsol-lean`, which keeps copies of some of them. Say in the pull request which files you changed; the maintainer updates the copies.
