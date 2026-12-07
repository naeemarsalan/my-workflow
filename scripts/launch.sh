#!/usr/bin/env bash
# launch.sh [stream ...]: starts each stream (default: all in STREAMS) in its own tmux window, creating its
# worktree on branch ws/<stream> if needed. Safe to re-run: a stream whose runner is alive is skipped.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
[ -n "$STREAMS" ] || { echo "STREAMS is empty: copy workflow.env.example to workflow.env" >&2; exit 1; }
cd "$ROOT"; rm -f STOP
LIST="${*:-$STREAMS}"
tmux has-session -t "$SESSION" 2>/dev/null || tmux new-session -d -s "$SESSION" -n overview -c "$ROOT" "watch -n 60 scripts/overview.sh"
for s in $LIST; do
  is_stream "$s" || { echo "$s is not in STREAMS; skipping"; continue; }
  [ -f ".agents/briefs/$s.md" ] || { echo "$s has no brief (scripts/new-stream.sh $s); skipping"; continue; }
  if [ "$s" != "$INTEGRATOR" ] && [ ! -d "$WT_DIR/$s" ]; then
    mkdir -p "$WT_DIR"
    if git show-ref -q --verify "refs/heads/ws/$s"; then git worktree add -q "$WT_DIR/$s" "ws/$s"; else git worktree add -q "$WT_DIR/$s" -b "ws/$s"; fi
  fi
  if runner_alive "$s"; then echo "$s is running; skipping"; continue; fi
  rm -f ".locks/park-$s"
  tmux kill-window -t "$SESSION:$s" 2>/dev/null || true
  tmux new-window -d -t "$SESSION" -n "$s" -c "$ROOT" "scripts/run-stream.sh $s; exec bash"
  echo "started $s"
done
