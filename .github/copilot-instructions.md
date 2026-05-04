# Copilot Instructions

This repository is a monorepo for AerieSwap. AI-generated suggestions must follow these constraints:

## General

- Preserve existing architecture boundaries across `contracts`, `clients`, `packages`, and `apis`.
- Prefer minimal, targeted changes over broad refactors.
- Do not introduce secrets, private keys, or environment values in code or docs.
- Keep commit messages Conventional Commit compatible with required scope values.

## EVM Contracts (`contracts/evm/core`)

- Preserve SPDX headers and upstream attribution when adapting code.
- Keep lock-scoped accounting behavior coherent with `Vault`, `SettlementGuard`, and `VaultReserve`.
- Use explicit safe casts and avoid unchecked conversions without validation.
- Add or update adversarial tests when changing external-call, accounting, or token-transfer behavior.
- Maintain `forge fmt` formatting and keep `forge test --offline` passing.

## Frontend (`clients/web`)

- Follow existing Next.js and package conventions.
- Do not introduce hidden telemetry or external runtime dependencies without explicit rationale.

## Licensing

- Do not remove or alter upstream license headers unless explicitly requested by maintainers.
- New files should include appropriate SPDX identifiers consistent with package licensing.

## Review expectation

- AI output is a draft. Maintainers must review line-by-line before merge.
