# AerieSwap

AerieSwap is a portfolio decentralized exchange project inspired by PancakeSwap. The goal is to rebuild the core pieces of an AMM-based DEX from the contracts up: liquidity pools, swaps, routing, token utilities, and a frontend trading experience.

This repository is intended for learning, experimentation, and portfolio work. It is an engineering prototype, not a production deployment. The contracts and applications are not audited and should not be used with real funds.

See `LICENSE` and `NOTICE.md` for repository-level licensing and upstream attribution notes. Packages that adapt GPL-licensed upstream code include package-level license files.

## Monorepo Structure

This project is structured as a monorepo to make the full DEX architecture easier to review. Contracts, frontend apps, SDKs, routing logic, and supporting services live in one workspace, so reviewers can follow how on-chain protocols connect to the user-facing trading experience.

## Planned Workspace

- `contracts/evm` - Solidity smart contracts, deployment scripts, and Foundry tests
- `packages/sdk` - TypeScript helpers for interacting with AerieSwap contracts
- `packages/router` - swap routing and quote logic
- `packages/tokens` - token lists, chain metadata, and token utilities
- `clients/web` - Next.js frontend swap and liquidity interface
- `apis/*` - optional API services for routing, indexing, or price data

## Goals

- Relearn smart contract development through direct implementation
- Adapt and study proven DEX patterns from PancakeSwap-style architecture
- Build a full-stack DeFi monorepo with contracts, packages, and frontend apps
- Keep the project understandable enough to explain in a portfolio or interview

## Status

Early development. The initial Foundry EVM contracts package and Next.js web client are in progress; shared packages and optional APIs have not been added yet.

## Quick Validation (EVM Core)

You can run EVM core checks either from package directory or from monorepo root.

From `contracts/evm/core`:

```shell
pnpm format-check
pnpm lint
forge test --offline --force
```

From repository root:

```shell
pnpm --filter @aerieswap/evm-core format-check
pnpm --filter @aerieswap/evm-core lint
pnpm --filter @aerieswap/evm-core test
```

See [SECURITY.md](./SECURITY.md) for disclosure workflow, threat assumptions, and known limitations.

## Getting Started

Install dependencies:

```shell
pnpm install
```

Initialize Foundry submodules:

```shell
git submodule update --init --recursive
```

Run all current checks:

```shell
pnpm check
```

Build the workspace:

```shell
pnpm build
```
