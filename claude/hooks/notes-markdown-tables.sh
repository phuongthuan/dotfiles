#!/usr/bin/env bash
# PostToolUse hook for Write, Edit and MultiEdit.
#
# For Markdown files under the Notes folder (backup copies are skipped):
#   1. Align tables with the same Prettier that Notes/employmenthero/CLAUDE.md names.
#   2. Exit 2 when a table line is wider than 120 columns, so the agent shortens the cells in the same turn.
#
# NOTES_ROOT and NOTES_PRETTIER can be overridden for tests.

set -u

NOTES_ROOT="${NOTES_ROOT:-$HOME/Documents/Notes}"
PRETTIER="${NOTES_PRETTIER:-$HOME/p/eh/eh-mobile-pro/node_modules/.bin/prettier}"
MAX_COLS=120

file=$(jq -r '.tool_input.file_path // empty' 2>/dev/null)
[ -n "$file" ] || exit 0

case "$file" in
  "$NOTES_ROOT"/*.md) ;;
  *) exit 0 ;;
esac

case "$file" in
  */backup/*) exit 0 ;;
esac

[ -f "$file" ] || exit 0
grep -q '^|' "$file" || exit 0

if [ -x "$PRETTIER" ]; then
  "$PRETTIER" --prose-wrap=preserve --write "$file" >/dev/null 2>&1 || true
fi

too_wide=$(python3 - "$file" "$MAX_COLS" <<'PY'
import sys

path, limit = sys.argv[1], int(sys.argv[2])
with open(path, encoding='utf-8') as handle:
    for number, line in enumerate(handle, 1):
        line = line.rstrip('\n')
        if line.startswith('|') and len(line) > limit:
            print(f'  line {number}: {len(line)} columns')
PY
)

if [ -n "$too_wide" ]; then
  {
    echo "Table lines over $MAX_COLS columns in $file:"
    echo "$too_wide"
    echo "Shorten the cells so that every table line is $MAX_COLS columns or fewer."
    echo "Move the removed detail into a sentence or bullet under the table, then save again."
  } >&2
  exit 2
fi

exit 0
