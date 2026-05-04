# AerieSwap EVM Contracts

Solidity contracts for the EVM version of AerieSwap. This package uses Foundry for builds, tests, formatting, and deployment scripts.

## License

This package is intended to contain Solidity code adapted from PancakeSwap Infinity contracts, where many source files use `GPL-2.0-or-later` SPDX headers and some periphery interfaces use `GPL-3.0-or-later`. Keep adapted code, SPDX headers, notices, and derivative work aligned with the upstream file-level licenses.

## Setup

Install Foundry:

```shell
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

Install contract dependencies:

```shell
forge install foundry-rs/forge-std@v1.16.0
```

`forge-std` is pinned in `foundry.lock` and checked in as a Git submodule reference. This keeps third-party contract tooling reproducible without copying the full dependency source into AerieSwap's own contract folders.

If you clone the repository fresh, initialize submodules before building:

```shell
git submodule update --init --recursive
```

## Commands

Build contracts:

```shell
pnpm build
```

Run tests:

```shell
pnpm test
```

The package test script runs `forge test --offline`. Offline mode keeps routine monorepo checks deterministic and avoids network-backed signature lookups during tests. Use plain `forge test` locally if you specifically want Foundry to resolve external signatures while showing traces.

Check formatting:

```shell
pnpm lint
```

Format contracts:

```shell
pnpm fmt
```

## Layout

```text
src/       Solidity contracts
test/      Foundry tests
script/    Deployment and interaction scripts
lib/       Foundry dependencies
```

## Architecture

See [ARCHITECTURE.md](./ARCHITECTURE.md) for the current accounting-layer model, token assumptions, transient lock mechanics, and planned AMM/hook/periphery/farms layers.

## Deployment Note

No canonical deployment script is published yet for the current accounting-layer contracts.

Do not use real funds or production private keys with these contracts. AerieSwap EVM core is still a learning and portfolio implementation and has not undergone a third-party audit.
