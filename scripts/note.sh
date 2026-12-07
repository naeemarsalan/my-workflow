#!/usr/bin/env bash
# note.sh [--owner] [--urgent] <stream> <text>
# Puts a request at the top of inbox/<stream>.md on main and commits only that file.
#   --owner   the text carries a decision of the person: quote their words in it; the item is marked as theirs
#   --urgent  also ends the stream's current loop at its next check, so it reads the note now, not in an hour
set -euo pipefail
. "$(dirname "$0")/lib.sh"
WHO=Orchestrator; URGENT=
while [ $# -gt 0 ]; do case "$1" in --owner) WHO="OWNER'S DECISION, relayed by the orchestrator"; shift ;; --urgent) URGENT=1; shift ;; *) break ;; esac; done
S=${1:?usage: note.sh [--owner] [--urgent] <stream> <text>}; shift; TEXT="$*"
[ -n "$TEXT" ] || { echo "no text" >&2; exit 2; }
cd "$ROOT"
[ "$(git rev-parse --abbrev-ref HEAD)" = main ] || { echo "the main checkout is not on main" >&2; exit 1; }
for _ in $(seq 1 12); do [ -e .git/MERGE_HEAD ] || [ -e .git/index.lock ] || break; sleep 15; done
[ -e .git/MERGE_HEAD ] || [ -e .git/index.lock ] && { echo "main is busy (merge or lock); try again" >&2; exit 1; }
F="inbox/$S.md"; [ -f "$F" ] || { echo "no $F (scripts/new-stream.sh $S)" >&2; exit 1; }
NOW="$(date -u '+%Y-%m-%d %H:%M UTC')"
python3 - "$F" "$WHO" "$NOW" "$TEXT" <<'PY'
import sys, pathlib
f, who, now, text = sys.argv[1:5]
p = pathlib.Path(f); t = p.read_text()
item = f"\n- [ ] **{who}, {now}:** {text}\n"
head, rest = (t.split("\n", 1) + [""])[:2] if t.startswith("# ") else ("", t)
p.write_text((head + "\n" + item + rest) if head else (item + rest))
PY
git add "$F"; git commit -q -m "Note to $S ($NOW)" -- "$F"
[ -n "$URGENT" ] && touch ".locks/urgent-$S"
echo "noted in $F${URGENT:+ (urgent: its loop ends at the next check)}"
