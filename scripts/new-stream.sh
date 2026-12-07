#!/usr/bin/env bash
# new-stream.sh <stream>: creates the brief, inbox and status for a stream. Add the name to STREAMS in workflow.env.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
S=${1:?usage: new-stream.sh <stream>}
case "$S" in *[!a-z0-9-]*|"") echo "stream names: lower-case letters, digits, hyphens" >&2; exit 2 ;; esac
cd "$ROOT"
[ -f ".agents/briefs/$S.md" ] || sed "s/<stream>/$S/g" .agents/briefs/_template.md > ".agents/briefs/$S.md"
[ -f "inbox/$S.md" ]  || printf '# Inbox: %s\n\nNewest at the top. Each item is a checkbox; tick it when done.\n' "$S" > "inbox/$S.md"
[ -f "status/$S.md" ] || printf 'WORKING\nFor the owner: not started.\n' > "status/$S.md"
echo "created .agents/briefs/$S.md inbox/$S.md status/$S.md"
is_stream "$S" || echo "now add '$S' to STREAMS in workflow.env"
