#!/usr/bin/env bash
# asks.sh <stream>: requests other streams wrote for <stream> on THEIR branches that have not reached main yet.
# Prints the lines each ws/* branch adds to inbox/<stream>.md compared with main. Read-only.
set -u
. "$(dirname "$0")/lib.sh"
STREAM=${1:?usage: asks.sh <stream>}
for b in $(git -C "$ROOT" for-each-ref --format='%(refname:short)' 'refs/heads/ws/*'); do
  [ "$b" = "ws/$STREAM" ] && continue
  out=$(git -C "$ROOT" diff "main...$b" -- "inbox/$STREAM.md" 2>/dev/null | grep '^+' | grep -v '^+++' | cut -c2-)
  [ -n "$out" ] && printf '=== from %s (not on main yet)\n%s\n' "$b" "$out"
done
exit 0
