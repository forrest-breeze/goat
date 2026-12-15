---
name: grill
description: Interview the user before building anything large. Use this BEFORE writing code or files whenever the user asks for a new product, app, tool, feature, module, integration, redesign, or any build that spans several files or leaves real decisions open, even if they sound sure and even if they did not ask to be questioned. Also use when the user says "grill me", "spec this out", or "what do you need to know". Skip for bug fixes, small edits, questions, work that already has a written spec, or when the user says to skip it.
argument-hint: "[what you want to build]"
---

# grill

Large builds go wrong on unstated assumptions, and a wrong assumption found after
the build costs a rebuild. A few minutes of pointed questions is cheaper. The goal
is that by the time code is written, nothing important is a guess.

## Is this large enough?

Grill when a wrong guess would mean redoing real work: a new product or app, a new
feature or module, a redesign, an integration, anything touching several files with
choices left open.

Do not grill for a bug fix, a small or mechanical edit, a question, a task with a
written spec, or when the user says "just build it" or "skip grill". If unsure, ask
one question, not ten.

## 1. Learn what you can first

Read the repo, README, CLAUDE.md, and anything the user linked. Never ask what the
code or docs already answer. Arrive with a guess for each open point so the user
is confirming or correcting, not writing from scratch.

## 2. Ask in rounds

Use AskUserQuestion, up to four questions a round. Give each question concrete
options, your recommended one first, and say in a few words what each option costs.
Only ask what would change what gets built.

Cover the ones that are still open:

- **Why and who:** the problem, who uses it, what success looks like.
- **Scope:** what is in, and what is explicitly out for now.
- **Behavior:** the main flows, then the awkward states: empty, loading, error,
  no permission, offline, very large input.
- **Data and integrations:** where data comes from, where it goes, what it talks to.
- **Constraints:** stack, existing patterns to follow, deadlines, security or
  compliance limits, devices and browsers.
- **Look and feel:** a reference, an existing screen to match, or a free hand.
- **Done:** how the user will check it works.

Push on answers:

- Pin down vague words. "Simple", "fast", "like X" each hide a decision.
- Point out contradictions between answers.
- Name decisions the user has not noticed they are making.
- "Whatever you think" is fine for details. For anything that shapes the
  architecture, give your recommendation and get a yes.

Stop when no remaining question would change the build. That is usually two or
three rounds. Do not pad.

## 3. Play it back

Write a brief in the chat, about fifteen lines:

```
Goal:
Users:
In scope:
Out of scope:
Key decisions:
Open risks:
Done when:
```

Ask for a go. Write no code and create no files before the user gives it.

## 4. Build

Build to the brief. If the work splits into independent parts, use the `delegate`
skill. If something comes up that the brief does not cover and it matters, ask;
do not guess and move on.
