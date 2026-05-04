# Contributing

## Workflow

1. Create a branch from `main`.
2. Keep changes scoped and focused.
3. Run relevant checks before opening a PR.
4. Use Conventional Commit format with a required scope.

## Local Checks

From repository root:

```shell
pnpm build
pnpm test
pnpm lint
pnpm format-check
```

For EVM core targeted validation:

```shell
pnpm --filter @aerieswap/evm-core format-check
pnpm --filter @aerieswap/evm-core lint
pnpm --filter @aerieswap/evm-core test
```

## AI-Assisted Contributions

AI tools are allowed (including Copilot/LLM agents), with strict review requirements:

- Treat AI output as untrusted draft code.
- Review all generated code line-by-line before commit.
- Verify SPDX headers and attribution are preserved.
- Add or update tests for changed behavior, especially contract accounting and external-call paths.
- Do not commit generated content that you cannot explain or defend.

Authors remain fully responsible for correctness, security, and licensing.

## Security

If you discover a vulnerability, follow the process in [SECURITY.md](./SECURITY.md).
