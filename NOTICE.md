# Notices

AerieSwap is a portfolio and learning project inspired by PancakeSwap-style decentralized exchange architecture.

This repository may include or adapt code from upstream open-source projects. When code is adapted, preserve upstream license headers, notices, and attribution in the affected package.

## Upstream References

- PancakeSwap frontend: GPL-3.0 licensed. Code adapted from `pancake-frontend` should remain under GPL-3.0-compatible terms in `clients/web`.
- PancakeSwap Infinity contracts: many source files use `GPL-2.0-or-later` SPDX headers, and some periphery interfaces use `GPL-3.0-or-later`. Code adapted from `infinity-core` or `infinity-periphery` should preserve upstream file-level SPDX headers and notices in `contracts/evm`.
- Foundry `forge-std`: included as a pinned Git submodule dependency under `contracts/evm/lib/forge-std`.

## Safety

AerieSwap contracts and applications are not audited and should not be used with real funds.
