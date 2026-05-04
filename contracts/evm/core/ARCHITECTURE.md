# AerieSwap EVM Architecture

This document describes the target architecture for AerieSwap EVM contracts. The current implementation is an initial accounting-layer implementation. The AMM, hook, periphery, and farms layers are planned work.

The design is inspired by PancakeSwap Infinity's modular model, where accounting, AMM logic, hooks, and rewards are separated into different layers. See the source references at the end of this document.

## Goals

- Keep token custody and settlement in a small core vault.
- Let multiple AMM implementations use the same vault accounting model.
- Make pool customization explicit through hook registration.
- Keep reward distribution outside the vault and pool managers.
- Prefer non-upgradeable core contracts unless a specific component has a clear reason to be upgradeable.
- Keep owner/admin powers narrow, documented, and eventually controlled by multisig or timelock.

## Current Status

Initial implementation:

- `Vault`: accounting, flash settlement, app registration, scoped pause, fee collection, surplus mint/burn/take flows.
- `VaultToken`: ERC6909-inspired internal accounting token for surplus balances.
- `Currency`: native/ERC20 currency abstraction.
- `BalanceDelta`: packed signed token deltas.
- `SettlementGuard`: transient-storage settlement ledger.
- `VaultReserve`: transient-storage sync checkpoint.
- `SafeCast`, `CustomRevert`: shared safety and revert helpers.
- Base interfaces for `IVault`, `IVaultToken`, `ILockCallback`, `IHooks`, and `IPoolManager`.

Not implemented yet:

- Pool manager contracts.
- Concentrated liquidity pools.
- Liquidity book pools.
- Hook callback interfaces per pool type.
- Position managers, routers, quoters, and settlement helpers.
- Farms/rewards contracts and off-chain reward calculation.

## Layer Model

```text
Users / Routers / Position Managers
        |
        v
Vault.lock(callbackData)
        |
        v
Pool Managers  ---> Hooks
        |
        v
Vault.accountAppBalanceDelta(...)
        |
        v
take / settle / mint / burn
```

### Accounting Layer

The accounting layer is the custody and settlement base of the protocol.

`Vault` owns the final token balances. Pool managers do not transfer tokens directly for every intermediate operation. Instead, they report balance changes to the vault with `accountAppBalanceDelta`.

`SettlementGuard` tracks temporary per-transaction deltas in transient storage:

- positive delta: the vault owes that address/caller currency
- negative delta: that address/caller owes the vault currency
- all deltas must be zero by the end of `lock`

`VaultReserve` stores the balance checkpoint used by `sync` and `settle` for ERC20 settlement. The normal ERC20 payment path is:

1. `sync(currency)`
2. transfer ERC20 into the vault
3. `settle()` or `settleFor(recipient)`

Native currency settlement skips the sync checkpoint and uses `msg.value`.

If an ERC20 has been synced in the current transaction and the caller wants to settle native currency afterwards, the caller must reset the transient checkpoint with `sync(NATIVE)` first. Transient storage is transaction-scoped, so this is not cross-transaction state, but it matters inside multicall/periphery flows.

`VaultToken` represents surplus balances already stored in the vault. Users can use `mint` to keep a positive delta as internal surplus, and later use `burn` to pay a negative delta without another ERC20 transfer.

### Atomic Lock Mechanics

`Vault.lock` is the entrypoint for flash accounting. It sets a transient locker, calls back into the caller, and requires all transient deltas to be settled before returning.

EVM revert mechanics are part of the safety model:

- if the callback reverts, all state changes made by the vault and inner calls in that call path revert
- if the end-of-lock settlement check reverts, transient locker and delta writes from that `lock` frame revert
- if `lock` returns successfully, all tracked deltas are zero

The vault intentionally allows any caller to use lock-gated functions while a lock is open. This is what lets routers, pool managers, hooks, and users compose inside one atomic operation. It also means integrations must treat untrusted calls during a lock as reentrancy surfaces.

### Currency Assumptions

The vault supports native currency and ERC20-like tokens that behave predictably under balance accounting.

For inbound ERC20 settlement, the vault credits the net balance increase after `sync`. For outbound ERC20 transfers through `take` and `collectFee`, the vault verifies that its own token balance decreases by exactly the accounted amount.

Unsupported or high-risk currency behavior:

- rebasing balances
- sender-side transfer fees that debit more than the requested amount
- tokens that report transfer success without moving balances
- tokens whose hooks mutate the vault balance during transfer
- tokens that can arbitrarily change balances outside transfers

Pool managers should reject unsupported currencies during pool creation. Periphery should avoid making untrusted calls between `sync` and `settle`.

Current scoped pause behavior:

- paused blocks app accounting
- paused blocks app fee collection
- paused blocks new surplus `mint`
- paused still allows `lock`, `sync`, `settle`, `settleFor`, `burn`, `take`, and `clear`

This keeps exit and reconciliation paths available during an emergency.

Current app disable behavior:

- disabled apps cannot perform app accounting
- disabled apps cannot collect fees
- existing app reserves remain in the vault until the app is re-enabled or a future governance-controlled reserve migration path is added

### AMM Layer

Pool managers are planned as singleton contracts. Each pool type should have its own singleton manager instead of deploying one pool contract per pair.

Planned pool managers:

- `CLPoolManager`: concentrated liquidity, similar to Uniswap v3-style ranges.
- `BinPoolManager`: liquidity book, with discrete price bins.

`PoolKey` identifies a pool and contains:

- sorted `currency0` and `currency1`
- hook contract
- pool manager
- LP fee or dynamic fee flag
- pool-specific parameters

`PoolId` is derived from `PoolKey` with `keccak256`. Functions that operate on already-created pools can use `PoolId`; functions that initialize or need full configuration should use `PoolKey`.

Pool managers should be registered apps in `Vault`. They are the only contracts expected to call app accounting for pool state changes.

### Concentrated Liquidity

The concentrated-liquidity manager should support range-based positions:

- ticks define discrete price points
- positions are bounded by `tickLower` and `tickUpper`
- tick spacing controls how granular positions can be
- initialization uses a `sqrtPriceX96` starting price

Expected core modules:

- `CLPoolManager`
- `ICLPoolManager`
- `ICLHooks`
- tick math and bitmap libraries
- liquidity math libraries
- position state libraries
- fee growth accounting

Expected periphery:

- non-fungible position manager, unless we intentionally choose another position representation
- liquidity helper library
- swap router support
- quoter support

### Liquidity Book

The liquidity-book manager should support discrete bins:

- `activeId` identifies the current bin
- `binStep` controls price movement between bins
- liquidity can be distributed across many bins in one call
- current-bin composition fees prevent free add/remove-liquidity swaps

Expected core modules:

- `BinPoolManager`
- `IBinPoolManager`
- `IBinHooks`
- bin math and price helper libraries
- liquidity configuration parsing
- fungible position accounting, likely ERC1155-like for bin shares

Expected periphery:

- bin position manager
- add/remove liquidity helpers
- routing and quoting support

### Hook Layer

Hooks are pool-level customization contracts. A pool's hook address and registered callbacks are part of `PoolKey`, so changing hook permissions should require creating a new pool.

The base `IHooks` interface currently only exposes `getHooksRegistrationBitmap`. Pool-specific hook interfaces should be added later because concentrated-liquidity and liquidity-book callbacks differ.

Planned hook support:

- before/after initialize
- before/after add liquidity
- before/after remove liquidity
- before/after swap
- before/after donate, if the pool manager supports donate
- optional return deltas where the pool type supports hook-provided fees or rebates
- dynamic LP fee overrides for pools that opt into dynamic fees

Hook deltas must flow back through the vault accounting model so hook fees and rebates settle through the same flash-accounting rules as pool deltas.

### Periphery Layer

Periphery contracts should keep user workflows ergonomic while leaving the vault and pool managers small.

Likely contracts:

- `Router`: swaps and multi-hop flows.
- `PositionManager`: add/remove liquidity and user-owned positions.
- `Quoter`: off-chain simulation helpers.
- `CurrencySettlement`: reusable sync/transfer/settle helper.
- `Multicall`: batched user actions.
- Permit2 or token approval helpers, if needed.

Periphery contracts should acquire the vault lock, call the relevant pool manager, and reconcile deltas before returning.

### Farms And Rewards

Farms should be separate from the vault and AMM core.

Planned pieces:

- `CampaignManager`: registers reward campaigns for pool manager + pool id pairs.
- `Distributor`: verifies Merkle proofs and pays reward tokens.
- Off-chain rewards job: computes pool fees, user contribution, reward allocation, and Merkle roots.
- Indexing layer: tracks campaigns, positions, fees, claims, and user reward state.

This layer should not be required for swaps, liquidity operations, or vault settlement.

## Contract Roadmap

| Area | Contracts | Purpose | Status |
| --- | --- | --- | --- |
| Accounting | `Vault`, `VaultToken` | Custody, flash settlement, surplus balances | Initial implementation |
| Accounting libraries | `SettlementGuard`, `VaultReserve`, `Currency`, `BalanceDelta`, `SafeCast`, `CustomRevert` | Shared core primitives | Started |
| Pool identity | `PoolKey`, `PoolId`, `IPoolManager` | Pool addressing and manager interface | Started |
| CL AMM | `CLPoolManager`, `ICLPoolManager`, CL libraries | Concentrated liquidity pools | Planned |
| Bin AMM | `BinPoolManager`, `IBinPoolManager`, bin libraries | Liquidity book pools | Planned |
| Hooks | `IHooks`, `ICLHooks`, `IBinHooks`, hook libraries | Pool customization callbacks | Planned |
| Periphery | routers, position managers, quoters | User-facing workflows | Planned |
| Farms | campaign manager, distributor, reward indexer | Incentive campaigns | Planned |

## Security Standards

Current standards to preserve:

- Use custom errors instead of revert strings where practical.
- Treat compiler and lint warnings as work items.
- Keep contracts small and layer-specific.
- Keep external calls and reentrancy surfaces covered by tests.
- Use explicit safe casts or documented lint suppressions.
- Use `Ownable2Step` for owner transfer safety.
- Use pause only where it improves incident response without freezing exits.
- Keep transient-storage assumptions covered by tests.

Before production:

- Replace owner EOA assumptions with multisig/timelock operations.
- Add invariant tests for vault settlement conservation.
- Expand malicious token and malicious callback tests.
- Add cross-contract integration tests once pool managers exist.
- Decide whether `VaultToken` should claim full ERC6909 interface support or remain ERC6909-inspired.
- Remove scaffold contracts such as `Counter`.
- Run third-party audit and dedicated economic review.

## Open Design Decisions

- Whether AerieSwap launches with both concentrated liquidity and liquidity book, or starts with one pool type.
- Whether app registration is permanently owner-controlled or moves to governance.
- Whether disabled app reserves should only be collectable after re-enabling, or whether governance should get a dedicated reserve migration path.
- Whether farms use only off-chain Merkle accounting or also support fully on-chain reward accounting.
- Whether hooks are permissionless at pool creation or subject to an allowlist for early deployments.

## Sources

- PancakeSwap Infinity overview: https://developer.pancakeswap.finance/contracts/infinity/overview
- PancakeSwap Vault/accounting layer: https://developer.pancakeswap.finance/contracts/infinity/overview/accounting-layer-vault
- PancakeSwap PoolManager layer: https://developer.pancakeswap.finance/contracts/infinity/overview/amm-layer-poolmanager
- PancakeSwap concentrated liquidity: https://developer.pancakeswap.finance/contracts/infinity/overview/amm-layer/concentrated-liquidity
- PancakeSwap liquidity book: https://developer.pancakeswap.finance/contracts/infinity/overview/amm-layer/liquidity-book
- PancakeSwap hooks: https://developer.pancakeswap.finance/contracts/infinity/overview/custom-layer-hook
- PancakeSwap farms: https://developer.pancakeswap.finance/contracts/infinity/overview/farms
- Solidity security considerations: https://docs.soliditylang.org/en/latest/security-considerations.html
- OpenZeppelin access control: https://docs.openzeppelin.com/contracts/5.x/access-control
