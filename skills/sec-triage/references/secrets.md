# secrets: credentials in code, config, and logs

Never repeat a secret's value in the conversation, in the report, or in a command.
Refer to it by kind and location: "a Stripe-style live key at `config/dev.ts:14`".
A value that has been echoed into a transcript has leaked a second time.

## Method

1. Triage the gitleaks findings. For each, look at the flagged line and decide:
   - **Live credential**: looks real and is for a real service. It needs rotating,
     not just deleting, because it is already in history. This is the finding.
   - **Placeholder or fixture**: obviously fake, an example value, or a test key for a
     sandbox. Dismiss, noting which.
   - **Cannot tell**: say so. Do not test a credential against a live service to find
     out.
2. The script scans the working tree. Git history is a separate question: if a live
   credential is found, or the user wants history covered, say that a history scan
   (`gitleaks git`) is a separate run.
3. Do the manual pass below. Scanners find strings that look like keys; they do not
   find a secret that is handled badly.

## Checklist

- Secrets come from a secret manager or environment at runtime, not from committed
  files. `.env` files with real values are ignored by git.
- No secret has a hardcoded fallback (`process.env.KEY || "sk_live_..."`).
- Client-side bundles contain only publishable keys. Anything prefixed for public
  exposure (`VITE_`, `NEXT_PUBLIC_`, `REACT_APP_`) is safe to publish.
- Secrets, tokens, full card or bank numbers, and auth headers are not logged, not
  put in error messages, and not sent to analytics or error trackers.
- Secrets are not passed in URLs or query strings, where they end up in logs.
- Test and production credentials are separate, and test code cannot pick up
  production ones.
- CI configuration, Dockerfiles, Terraform, and scripts do not embed credentials or
  print them. Terraform state and debug logs are not committed.
- Private keys and certificates in the repo are either public material or test-only.
- Encryption keys are not derived from constants, and are not stored beside the data
  they protect.
