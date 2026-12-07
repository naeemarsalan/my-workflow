#!/usr/bin/env bash
# park.sh <stream ...> | --all [--now]
# Asks streams to stop at the end of their current loop (nothing is cut off mid-step).
#   --now   also kills the tmux windows at once; a publish or apply in progress may be left half done
set -euo pipefail
. "$(dirname "$0")/lib.sh"
NOW=; LIST=
for a in "$@"; do case "$a" in --all) LIST="$STREAMS" ;; --now) NOW=1 ;; *) LIST="$LIST $a" ;; esac; done
[ -n "$LIST" ] || { echo "usage: park.sh <stream ...> | --all [--now]" >&2; exit 2; }
for s in $LIST; do
  touch "$ROOT/.locks/park-$s"
  if [ -n "$NOW" ]; then
    a="$(cat "$ROOT/.locks/agent-$s" 2>/dev/null || true)"; [ -n "$a" ] && kill -TERM -- "-$a" 2>/dev/null || true
    tmux kill-window -t "$SESSION:$s" 2>/dev/null || true; rm -f "$ROOT/.locks/agent-$s" "$ROOT/.locks/pid-$s"; echo "stopped $s now"
  else echo "parked $s (stops at the end of its loop; restart with scripts/launch.sh $s)"; fi
done
