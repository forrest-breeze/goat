# Rules

One rule per bullet: a short name, then the rule. The reviewer cites the name.
Add, change or delete freely. Project rules in a repo's `CLAUDE.md` or
`.claude/rules.md` are checked too and win over these.

## Security

- **no-secrets**: No credentials, API keys or tokens in code, tests, fixtures or
  comments. Read them from the environment or a secret store.
- **fake-ids**: No real production API keys, merchant IDs or customer identifiers
  anywhere. Sample data uses obviously fake placeholders.
- **validate-input**: Code that touches authentication, secrets, payment data or
  PII validates its input explicitly where the data enters.
- **least-privilege**: That same code asks for the narrowest scope, role or
  permission that works.

## Starter defaults (placeholders, replace with your own)

- **stay-in-scope**: Change only what the task needs. No drive-by refactors,
  renames or reformatting.
- **no-leftovers**: No debug logging, commented-out code or dead code left behind.
- **no-silent-failures**: Errors are handled or surfaced. No empty `catch`, no
  swallowed promise rejections.
- **no-type-escapes**: No `any`, `@ts-ignore`, `eslint-disable` or the like
  without a comment that says why.
- **match-the-codebase**: Follow the naming, file layout and libraries the
  surrounding code already uses. A new dependency is called out to the user.
