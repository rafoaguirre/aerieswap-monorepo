export default {
  extends: ['@commitlint/config-conventional'],
  rules: {
    // Enforce scope for better commit organization
    'scope-empty': [2, 'never'], // Error if scope is missing
    'scope-case': [2, 'always', 'kebab-case'],

    // Define allowed scopes for this monorepo
    'scope-enum': [
      2,
      'always',
      [
        // Workspace-level
        'workspace',
        'monorepo',
        'deps',
        'ci',
        'config',

        // Codebase categories
        'apis',
        'contracts',
        'clients',
        'packages',

        // Contracts codebases
        'evm',
        'solana',
        'sui',

        // clients codebases
        'web',
        'mobile',

        // Shared packages
        'utils',
        'shared',
        'ui',
        'components',

        // Infrastructure
        'infra',
        'docker',
        'k8s',
        'terraform',

        // Documentation
        'docs',
      ],
    ],

    // Allow multiple scopes like "feat(api, web):"
    'scope-max-length': [2, 'always', 50],
  },
};
