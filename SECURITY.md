# Security Policy

## Scope

This repository is a public engineering prototype for AerieSwap. It is not audited for production use and must not be used with real funds.

Current priority review scope:

- `contracts/evm/core/src`
- `contracts/evm/core/test`
- `contracts/evm/core/ARCHITECTURE.md`

## Reporting A Vulnerability

Please report security issues privately at `bugs@rafaeloaguirre.com`.

Do not publish proof-of-concept exploit details until maintainers confirm remediation or an agreed disclosure timeline.

## Known Limitations

- The EVM core is an initial accounting-layer implementation; pool managers and routing/periphery are still in progress.
- Contract behavior depends on strict integration discipline around lock-scoped flows and token admission.
- Token models with non-standard balance behavior (rebasing or externally mutable balances) are out of scope unless explicitly supported.
- Third-party formal audits and economic reviews have not been completed.

## Deployment Warning

Any deployment from this repository should be treated as test-only and non-custodial for real user funds.
