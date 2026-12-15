#!/bin/bash
# Hooks for the rules-review skill. Reads the hook's JSON on stdin.
#   hook.sh track   PostToolUse on Edit|Write|NotebookEdit: note each code file edited this session.
#   hook.sh gate    Stop: if code was edited since the last review, ask Claude for one rules review.
# Turn both off:  touch ~/.claude/state/rules-review/off
set -u

dir="$HOME/.claude/state/rules-review"
[ -e "$dir/off" ] && exit 0

input="$(cat)"
sid="$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null)"
[ -n "$sid" ] || exit 0
list="$dir/$sid.files"

case "${1:-}" in
  track)
    f="$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")"
    [ -n "$f" ] || exit 0
    case "$f" in
      "$HOME/.claude/"*|/tmp/*|/private/tmp/*|/var/folders/*|/private/var/folders/*) exit 0 ;;
      */node_modules/*|*/.git/*|*/dist/*|*/build/*|*/.next/*|*/vendor/*) exit 0 ;;
    esac
    case "${f##*.}" in
      ts|tsx|js|jsx|mjs|cjs|py|go|rs|rb|java|kt|swift|c|h|cc|cpp|cs|php|sql|sh|css|scss|html|vue|svelte|ipynb) ;;
      *) exit 0 ;;
    esac
    mkdir -p "$dir"
    grep -qxF -- "$f" "$list" 2>/dev/null || printf '%s\n' "$f" >>"$list"
    ;;

  gate)
    [ -s "$list" ] || exit 0
    # Already continuing because of this hook: the review just ran. Its own fixes
    # are not reviewed again, so drop them and let Claude stop.
    if [ "$(jq -r '.stop_hook_active // false' <<<"$input")" = "true" ]; then
      rm -f "$list"
      exit 0
    fi
    files="$(cat "$list")"
    rm -f "$list"
    find "$dir" -name '*.files' -mtime +2 -delete 2>/dev/null
    jq -n --arg files "$files" '{
      decision: "block",
      reason: ("Code was edited this turn and has not had a rules review. Run the rules-review skill on these files, then finish:\n" + $files)
    }'
    ;;
esac
exit 0
