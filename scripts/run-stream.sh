#!/usr/bin/env bash
# run-stream.sh <stream> [max-loops]
# Runs one stream as a loop of fresh agent sessions until its status says DONE, it is parked, or the loops run out.
# The agent has no memory between loops: the brief, the inbox and the status file are its memory.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
STREAM="${1:?usage: run-stream.sh <stream> [max-loops]}"; MAX="${2:-$MAX_LOOPS}"
WT="$(wt_of "$STREAM")"; cd "$WT" || { echo "no worktree $WT (scripts/launch.sh creates it)"; exit 1; }
renice -n 10 -p $$ >/dev/null 2>&1 || true

# One runner per stream.
exec 8>"$ROOT/.locks/stream-$STREAM.lock"
flock -n 8 || { echo "== $STREAM already has a runner; skipping"; exit 0; }
rm -f "$ROOT/.locks/finished-$STREAM"
echo $$ > "$ROOT/.locks/pid-$STREAM"; trap 'rm -f "$ROOT/.locks/pid-$STREAM"' EXIT

# Credentials: an allow-list. A stream that is not on it runs with the file's variables unset.
if [ -n "${CRED_ENV_FILE:-}" ] && [ -f "$CRED_ENV_FILE" ]; then
  case " ${CRED_STREAMS:-} " in
    *" $STREAM "*) set -a; . "$CRED_ENV_FILE"; set +a; echo "[credentials: given]" ;;
    *) for v in $(grep -oE '^[A-Za-z_][A-Za-z0-9_]*=' "$CRED_ENV_FILE" | tr -d '='); do unset "$v"; done; echo "[credentials: none]" ;;
  esac
fi
export STREAM PATH="$WT/bin:$ROOT/bin:$PATH"
LIMIT="$(setting_for MAX_LOOP_MINUTES "$STREAM")"; LIMIT="${LIMIT:-0}"
CMD="$(setting_for AGENT_CMD "$STREAM")"; [ -n "$CMD" ] || { echo "AGENT_CMD is not set in workflow.env"; exit 1; }

# What would give this stream something new to do: its inbox on main and asks on other branches;
# for the integrator, any stream branch moving.
work_sig() {
  if [ "$STREAM" = "$INTEGRATOR" ]; then
    { git -C "$ROOT" for-each-ref --format='%(objectname)' 'refs/heads/ws/*'; git -C "$ROOT" rev-parse "main:inbox/$STREAM.md" 2>/dev/null; } | sha1sum | cut -c1-12
  else
    { git -C "$ROOT" rev-parse "main:inbox/$STREAM.md" 2>/dev/null; "$ROOT/scripts/asks.sh" "$STREAM" 2>/dev/null; } | sha1sum | cut -c1-12
  fi
}
stop_asked() { [ -f "$ROOT/STOP" ] || [ -f "$ROOT/.locks/park-$STREAM" ]; }
open_items() { git -C "$ROOT" show "main:inbox/$STREAM.md" 2>/dev/null | grep -q '^- \[ \]'; }
# Sleep until there is new work or a stop; gives up after six hours.
wait_for_work() {
  local since="$1" n=0
  echo "[idle since $(date +%T): $2; waiting for new work]"
  while [ "$(work_sig)" = "$since" ] && ! stop_asked && [ $n -lt 720 ]; do sleep 30; n=$((n+1)); done
  echo "[woken $(date +%T)]"
}
# Run the agent; end it after LIMIT minutes or when an urgent note arrives (never when LIMIT is 0).
run_agent() {
  setsid bash -c "$CMD" & local pid=$! start=$SECONDS why=""
  echo "$pid" > "$ROOT/.locks/agent-$STREAM"     # park.sh --now ends the agent through this
  while kill -0 "$pid" 2>/dev/null; do
    sleep 20
    [ "$LIMIT" -gt 0 ] || continue
    [ -f "$ROOT/.locks/urgent-$STREAM" ] && why="an urgent note arrived"
    [ $((SECONDS - start)) -ge $((LIMIT * 60)) ] && why="the loop reached $LIMIT minutes"
    if [ -n "$why" ]; then
      echo "[ending this loop: $why]"; kill -TERM -- "-$pid" 2>/dev/null; sleep 15; kill -KILL -- "-$pid" 2>/dev/null; break
    fi
  done
  wait "$pid" 2>/dev/null; rm -f "$ROOT/.locks/urgent-$STREAM" "$ROOT/.locks/agent-$STREAM"
}

SIG=""; LAST_MODEL=""; LAST_COMMITS=9
for i in $(seq 1 "$MAX"); do
  [ -f "$ROOT/STOP" ] && { echo "STOP file present, exiting"; break; }
  [ -f "$ROOT/.locks/park-$STREAM" ] && { echo "parked, exiting"; break; }
  S="status/$STREAM.md"
  if [ -f "$S" ] && head -1 "$S" | grep -q '^DONE' && ! open_items; then
    wait_for_work "$(work_sig)" "status is DONE and the inbox has no open items"; stop_asked && continue
  elif [ -n "$SIG" ] && [ "$LAST_COMMITS" -le 1 ] && [ "$(work_sig)" = "$SIG" ] && ! open_items; then
    # The last loop changed nothing of substance and nothing new arrived: do not burn a loop.
    wait_for_work "$SIG" "the last loop made $LAST_COMMITS commit(s) and nothing new arrived"; LAST_MODEL=""; stop_asked && continue
  fi
  echo; echo "================ $STREAM  loop $i/$MAX  $(date '+%F %T') ================"
  MODEL="$MODEL_EXEC"
  ROLE="execution loop: run, test, fix and apply what is already designed. If something needs real design, describe it in status/$STREAM.md, create status/$STREAM.needs-design and stop; the next loop runs on a stronger model."
  if [ "$LAST_MODEL" = "$MODEL_EXEC" ] && [ "$LAST_COMMITS" -le 1 ]; then echo "[escalating: the last execution loop got nowhere]"; touch "status/$STREAM.needs-design"; fi
  FORCE="$(cat "$ROOT/.locks/model-$STREAM" 2>/dev/null || true)"
  if [ "$i" = 1 ] || [ "$STREAM" = "$INTEGRATOR" ] || [ -f "status/$STREAM.needs-design" ] || [ -n "$FORCE" ]; then
    MODEL="${FORCE:-$MODEL_DESIGN}"; rm -f "status/$STREAM.needs-design"
    ROLE="design loop: you are on the stronger model. Do the designing and the substantial writing now, and leave precise, checkable next steps in your status file for the cheaper execution loops that follow."
  fi
  PROMPT="You are the '$STREAM' stream of this project. This is loop $i of at most $MAX; you have no memory of earlier loops, this run is not resumed after it ends, and nothing notifies you later. FIRST: git merge main; run $ROOT/scripts/asks.sh $STREAM (requests other streams wrote for you that are not merged yet: treat them as inbox items); read AGENTS.md, CONTRACT.md, .agents/briefs/$STREAM.md, status/$STREAM.md and inbox/$STREAM.md. THEN write one line at the top part of status/$STREAM.md saying what this loop will do, and commit it. Answer every open inbox item by name in your status. Carry the work forward as far as you can, following AGENTS.md exactly; commit as you go; update your status after each finished step. Before any step that takes more than a few minutes, run asks.sh and read your inbox again. Never end the run while something you started that changes real state is still running: wait for it, read the result, record it. Before you stop, make status/$STREAM.md true and commit it. This is a $ROLE"
  [ "$LIMIT" -gt 0 ] && PROMPT="$PROMPT This loop is ended after $LIMIT minutes: keep steps small and your status current."
  export PROMPT MODEL ROLE
  HEAD_BEFORE="$(git rev-parse HEAD)"; SIG="$(work_sig)"
  echo "[model: $MODEL]"
  run_agent 2>&1 | tee -a "$ROOT/logs/$STREAM.log"
  LAST_MODEL="$MODEL"; LAST_COMMITS="$(git rev-list --count "$HEAD_BEFORE"..HEAD 2>/dev/null || echo 0)"
  sleep 5
done
date -u '+%F %T' > "$ROOT/.locks/finished-$STREAM"
echo "== $STREAM runner finished at $(date '+%F %T'). Status: $(head -1 "status/$STREAM.md" 2>/dev/null)"
