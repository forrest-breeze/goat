---
name: rules-review
description: Check code changed in this session against the user's written rules (rules.md plus project rules) and fix or report what breaks them. Use whenever the Stop hook asks for a rules review, after a subagent finishes editing code, and when the user types /rules-review or asks "does this follow my rules" or "review this against my rules". This is a rules check, not a bug hunt; use code-review for bugs.
argument-hint: "[files or paths]"
---

# rules-review

A fixed list of rules, checked by fresh eyes after code changes. The main session
runs this as the orchestrator: it gathers what changed, hands the reading to a
read-only reviewer that did not write the code, then fixes or reports.

## 1. What changed

Use the first that applies:

1. Paths the user passed: $ARGUMENTS
2. The files the Stop hook listed.
3. The files edited in this conversation, by you or by subagents. In a git repo,
   also check `git status --porcelain` for files changed by shell commands.

Leave out generated files, lock files, and vendored code.

## 2. The rules

- `rules.md` in this skill's folder, beside this `SKILL.md`. Always.
- The project's own rules, if present: `CLAUDE.md` at the project root and
  `.claude/rules.md`. Where they conflict with `rules.md`, the project wins.

## 3. Review

**Small change** (one or two files, under about 30 changed lines): read the rules
and check the change yourself. A subagent would cost more than the change did.

**Anything larger:** spawn one `rules-reviewer` agent (or `general-purpose` if that
agent is not available). Brief it with:

- the list of changed files, as absolute paths
- the paths of the rule files
- one line on what the change was for, and which parts of each file changed
  (function or section names), so it judges the new code and not the whole file

More than about 15 files: split by directory across up to three reviewers, started
in one message.

Ask for findings only, each as `rule name: file:line: what breaks it: smallest fix`,
or a plain "No findings" with the list of files read.

## 4. Act on findings

- Open each cited line and confirm the finding. Drop the ones that are wrong.
- Fix clear violations yourself with the smallest change that satisfies the rule.
- If a fix would change behavior, or the rule can be read two ways, do not fix it.
  Report it and let the user decide.
- One pass. Do not review your own fixes again; the hook will not ask twice in a turn.

## 5. Report

Keep it short:

```
Rules review: <n> files, <m> findings
Fixed:      <rule>: <file:line>: <what changed>
Needs you:  <rule>: <file:line>: <the question>
```

If nothing was found, say so in one line and name the files checked.

If the user overrides the same rule more than once, or a new rule keeps coming up,
suggest the edit to `rules.md`. Do not change `rules.md` without being asked.
