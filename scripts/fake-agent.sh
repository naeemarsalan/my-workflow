#!/usr/bin/env bash
# A stand-in for the agent, to try the harness without one: AGENT_CMD='scripts/fake-agent.sh' scripts/launch.sh
# Writes one line to the stream's status, commits it, and says DONE on its third loop.
set -eu
f="status/$STREAM.md"; n=$(grep -c '^- loop' "$f" 2>/dev/null || true)
first=WORKING; [ "$n" -ge 2 ] && first=DONE
{ echo "$first"; echo "For the owner: fake agent, loop $((n+1)), model $MODEL."; grep '^- loop' "$f" 2>/dev/null || true; echo "- loop $((n+1)) at $(date -u +%T)"; } > "$f.new"
mv "$f.new" "$f"; git add "$f"; git commit -q -m "$STREAM: fake loop $((n+1))"
echo "fake agent: $STREAM loop $((n+1)) -> $first"
