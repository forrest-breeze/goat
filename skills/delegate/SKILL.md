---
name: delegate
description: Split work across subagents and run them in parallel. Use when the user types /delegate or says "delegate", "fan out", "use subagents", or "in parallel", and use it on your own whenever a task has two or more parts that do not depend on each other, needs a search across many files, or includes a side task that should not block the main work. Not for small tasks, single lookups, or edits that touch the same files.
argument-hint: "[task to hand off]"
---

# delegate

Subagents buy speed and keep search output out of the main context. They cost
tokens, and each one knows only what its brief says. So delegate when the parts
are truly separate, and write briefs a stranger could act on.

If the user typed `/delegate <task>`, that task is: $ARGUMENTS
They asked for it, so hand it off even if it is a single piece.

## 1. Decide

Delegate when there are two or more independent parts, a broad search, or a side
task. Do it yourself when it is a few tool calls, when the next step depends on
the result, or when the parts edit the same files.

## 2. Split

- One clear outcome per agent.
- No two agents write the same file. If parts overlap, merge them or run them in
  sequence.
- At most four agents unless the user asks for more.

## 3. Pick the agent

- `Explore`: finding things across the codebase. Read-only.
- `Plan`: designing an approach before anyone writes code. Read-only.
- `general-purpose`: anything that edits files or runs commands.

## 4. Brief each one

The brief is all the agent has. Include:

- **Goal:** the outcome, and why it matters.
- **Known:** what you already found or ruled out, with file paths.
- **Scope:** which files it may change, and what to leave alone.
- **Done when:** a check it can run (typecheck, a test, a command).
- **Return:** what to report: files changed, what was verified, what was not,
  open questions. Ask for facts with `file:line`, not a narrative.

Do not hand an agent your conclusion to confirm. Give it the question.

## 5. Launch and wait

Start all agents in one message so they run in parallel. While they run, do only
work that does not overlap theirs. Never guess a result before it arrives.

## 6. Check and report

Agents report mistakes as confidently as findings. Before relying on a result,
read the diff or re-run the check it claims passed. Then join the pieces and tell
the user, per agent: what it did, what was verified, and anything that failed or
was skipped.

Code edited by subagents goes through the `rules-review` skill like any other code.
