#!/usr/bin/env bash
# overview.sh: one line per stream: runner state, status line, age of the status, open inbox items. Read-only.
# Stopped runners and stale statuses come first, because those are what an orchestrator must act on.
set -u
. "$(dirname "$0")/lib.sh"
now=$(date +%s)
free=$(df -BG --output=avail "$ROOT" | tail -1 | tr -dc 0-9)
[ "$free" -lt "$MIN_FREE_GB" ] && echo "!! disk: ${free}G free (under ${MIN_FREE_GB}G)"
for w in ${WATCH_FILES:-}; do
  f="${w%%:*}"; m="${w##*:}"
  if [ ! -e "$f" ]; then echo "!! watch: $f is missing"; else a=$(( (now - $(stat -c %Y "$f")) / 60 )); [ "$a" -gt "$m" ] && echo "!! watch: $f has not changed for ${a} min (limit $m)"; fi
done
for s in $STREAMS; do
  f="$(wt_of "$s")/status/$s.md"
  if runner_alive "$s"; then run=running; else run=STOPPED; [ -f "$ROOT/.locks/park-$s" ] && run=parked; fi
  if [ -f "$f" ]; then st="$(head -1 "$f" | cut -c1-40)"; age=$(( (now - $(stat -c %Y "$f")) / 60 )); else st="(no status)"; age=-1; fi
  open=$(git -C "$ROOT" show "main:inbox/$s.md" 2>/dev/null | grep -c '^- \[ \]')
  flag=" "; [ "$run" = STOPPED ] && flag="!"
  [ "$run" = running ] && [ "$age" -gt "$STALE_MINUTES" ] && case "$st" in WORKING*) flag="~" ;; esac
  printf '%s %-14s %-8s %-42s status %4s min   open inbox %s\n' "$flag" "$s" "$run" "$st" "$age" "$open"
done | sort -k1,1r
echo "  ! = runner stopped (scripts/launch.sh <stream>)    ~ = WORKING but the status is stale: read its log before reporting from it"
