---
name: sec-triage
description: Scoped, low-token security review of ONE area of a codebase at a time (auth and access control, input handling, file uploads, dependency usage, or secrets). Runs ordinary scanners (npm audit / pip-audit, Semgrep, gitleaks) for the heavy lifting, then triages only their findings plus the relevant files, and adds a short human-style pass for what scanners miss, such as broken access checks. Use this whenever the user asks for a security audit, security check, vuln review, "is this endpoint/module safe", "check auth on X", "triage npm audit / semgrep / gitleaks output", or wants a second pair of eyes on a module's security, even if they say "audit the whole repo" (this skill turns that into scoped runs). Not for reviewing a pending diff or PR; use security-review for that.
---

# sec-triage

A security review that stays cheap by doing three things: one area per run, scanners
before reading, and reading only what the findings and the checklist point at.

Whole-repo audits are what burn tokens, and they produce shallow results because
attention is spread across everything. A narrow run reads less and finds more. Treat
the output as a second pair of eyes, not a sign-off, and say so in the report.

## 1. Fix the scope

A run needs an **area** and a **path**.

| Area | Covers | Scanner | Checklist |
|---|---|---|---|
| `auth` | authentication, sessions/tokens, authorization, tenant isolation | Semgrep | `references/auth.md` |
| `input` | validation, injection, SSRF, deserialization, output encoding | Semgrep | `references/input.md` |
| `uploads` | file upload/download, storage paths, content handling | Semgrep | `references/uploads.md` |
| `deps` | vulnerable packages and whether the vulnerable code is reachable | npm audit / pip-audit | `references/deps.md` |
| `secrets` | credentials in code, config, logs | gitleaks | `references/secrets.md` |

- If the user named both, go.
- If they named an area but no path, locate it with a few targeted greps (route
  definitions, middleware names, `multer`, `verify`, and so on) and state the path you
  chose. Do not read files to find the scope; grep and directory listings are enough.
- If they asked for "the whole repo" or gave nothing, do not start reading. List the
  top-level modules (`ls`, not file contents), propose the two or three areas most
  worth a run given what the code does, and start on the first unless the choice is
  unclear enough to ask.
- If the scope is large (roughly more than 15 source files to read), split it and say
  which slice this run covers. A second run is cheaper than one diluted run.

If the repo has its own security checklist (for example `.claude/skills/review-security.md`
or a security section in `CLAUDE.md`), read it. It knows the domain rules, such as
which IDs must be tenant-scoped, and it takes priority over the generic checklists here.

## 2. Scan

```bash
<skill-dir>/scripts/scan.sh <area> <path> [more paths...]
```

It prints a short summary (counts by severity, rule, and file) and writes normalized
findings to a `findings.jsonl` whose path is in the summary. Raw scanner output is in
`raw/` beside it; leave it there unless a finding needs a detail the normalized line
lacks.

Things to know:

- It never installs anything. A missing scanner shows up as `skipped:` with the
  install command. Tell the user, carry on with the manual pass, and record in the
  report that scanner coverage was absent. Do not install tools unprompted.
- `FAILED:` means the scanner ran and broke. Report the message; do not treat it as
  zero findings.
- gitleaks output is redacted and the script drops the matched value. Keep it that
  way: when you look at a flagged line, describe the kind of credential and its
  location, never repeat the value.
- `SEMGREP_CONFIG="p/foo p/bar"` overrides the rule packs, which is useful when the
  repo has its own rules or a pack name is rejected.
- If the user already has scanner output (a pasted report, a CI artifact), skip the
  script and triage that.

## 3. Triage the findings

Work from the summary first. With many findings, group by rule or package and judge
the group, then sample, instead of walking every line.

For each finding or group, read only the flagged region (the lines around `file:line`,
plus the caller or middleware if the verdict depends on it) and decide:

- **Real**: reachable with attacker-controlled input, or a secret that is live.
  Say how it would be exploited in one or two sentences.
- **False positive**: say why in a clause (test fixture, constant input, already
  validated upstream at `file:line`).
- **Needs context**: you cannot tell without information outside the scope. Say what
  would settle it.

A finding is not real just because a scanner printed it, and not false just because
the severity is low. The verdict comes from the code.

For `deps`, severity alone is not the answer. Read `references/deps.md`: the question
is whether this codebase calls the vulnerable code path.

## 4. Manual pass

Scanners match patterns; they do not know what the code is supposed to allow. Read the
checklist for the area and review the scoped files against it. This is where broken
access checks, missing ownership checks, and logic flaws get found, so it is worth
doing even when the scanner returned nothing.

Stay inside the scope. If something outside it looks wrong, note it under "Not
covered" as a lead for another run instead of following it.

## 5. Report

Report in the conversation; do not write a file unless asked. Do not change code
unless asked; give the fix as a description or a short snippet.

```
## sec-triage: <area> in <path>

**Verdict:** <one or two sentences: the worst thing found, or that nothing actionable was found>

### Findings
1. **<short title>** (<Critical|High|Medium|Low>, <scanner rule | manual>)
   `path/to/file.ts:42`
   What: <what is wrong>
   Exploit: <how someone abuses it>
   Fix: <the change>

### Scanner noise
<N> findings dismissed: <grouped reasons in a line or two>

### Not covered
- <scanners skipped or failed>
- <files or flows outside this run, and any leads noticed there>
- <questions that need an answer from someone who knows the system>
```

Order findings by what an attacker gains, not by scanner severity. Leave out a section
that would be empty, except "Not covered", which always appears: a reader has to know
what this run did not look at before relying on it.
