# AerieSwap Web

Next.js frontend for AerieSwap.

## License

This package is intended to contain frontend code adapted from the GPL-3.0 licensed PancakeSwap frontend. Keep adapted code, notices, and derivative work in this package under GPL-3.0-compatible terms.

## Commands

Run the development server:

```shell
pnpm dev
```

Build the app:

```shell
pnpm build
```

Lint:

```shell
pnpm lint
```

Type-check:

```shell
pnpm type-check
```

From the repository root, this app is included in:

```shell
pnpm check
pnpm build
```

## Notes

The production build currently uses `next build --webpack`. Turbopack hit a local sandbox/process limitation during verification, while the Webpack build completed successfully.
