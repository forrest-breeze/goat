# goat

A small stack for Claude Code: four skills, one agent and one hook that make Claude
ask before it builds, split work sensibly, and check its own edits against rules you
wrote down.

It is a folder of plain [Agent Skills](https://agentskills.io) (`skills/<name>/SKILL.md`)
that is also a Claude Code plugin.

## What is in it

| Skill | What it does | Runs when |
|---|---|---|
| `grill` | Asks pointed questions in rounds before a large build, then plays back a brief and waits for a go. | Before a new app, feature, integration or redesign. |
| `delegate` | Splits work across subagents with briefs a stranger could act on, then checks what they report. | A task has independent parts, or you type `/delegate`. |
| `rules-review` | Checks the code edited this turn against `rules.md` and the project's own rules, fixes clear violations, and reports the rest. | A Stop hook asks for it after a turn that edits code, or you type `/rules-review`. |
| `sec-triage` | A scoped security review of one area at a time (auth, input, uploads, deps, secrets). Scanners first, then a short manual pass. | You ask for a security check of a module. |

Also included:

- `agents/rules-reviewer.md`: a read-only agent that `rules-review` hands larger
  reviews to, so the code is read by something that did not write it.
- `hooks/hooks.json`: notes each code file edited in a session and asks for one
  rules review before Claude stops.
- `templates/CLAUDE.md`: three lines that tell Claude when to use the skills.

## Install

### As a plugin (skills, agent and hook)

In Claude Code:

```
/plugin marketplace add forrest-breeze/goat
/plugin install goat@goat
```

Skills from a plugin are namespaced, so `grill` becomes `goat:grill`.

### Skills only

```bash
npx skills add forrest-breeze/goat
```

This copies the skill folders and nothing else. `grill`, `delegate` and `sec-triage`
work alone. `rules-review` still works when you call it, but without the hook it is
not asked for automatically, and without the agent it falls back to a
general-purpose subagent.

### Then add the workflow rules

A plugin cannot install a `CLAUDE.md`. Copy the lines from
[`templates/CLAUDE.md`](templates/CLAUDE.md) into your `~/.claude/CLAUDE.md`.

## Your rules

`rules-review` checks against
[`skills/rules-review/rules.md`](skills/rules-review/rules.md). It ships with a short
security section and a few starter defaults. Replace them with your own: one bullet
per rule, a short name, then the rule.

A project's `CLAUDE.md` and `.claude/rules.md` are checked too, and they win where
they disagree with `rules.md`.

To turn the hook off without uninstalling:

```bash
mkdir -p ~/.claude/state/rules-review && touch ~/.claude/state/rules-review/off
```

## Requirements

- `jq`, for the rules-review hook.
- Optional, for `sec-triage`: Semgrep, gitleaks, and `npm audit` or `pip-audit`.
  The scan script never installs anything. A missing scanner is reported and skipped.

## Working on it

To edit the skills and have Claude Code pick up changes at once, clone the repo and
link the folders instead of installing the plugin:

```bash
git clone https://github.com/forrest-breeze/goat && cd goat
for s in skills/*/; do ln -s "$PWD/${s%/}" ~/.claude/skills/; done
ln -s "$PWD/agents/rules-reviewer.md" ~/.claude/agents/
```

Then add the two hooks to `~/.claude/settings.json`, pointing at
`~/.claude/skills/rules-review/scripts/hook.sh` (see `hooks/hooks.json` for the
shape). Do not also install the plugin on the same machine, or the hook runs twice.

## License

MIT
