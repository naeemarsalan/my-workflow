# shellcheck shell=bash
# Sourced by the other scripts: finds the repository, reads workflow.env, sets defaults.
ROOT="$(git -C "$(dirname "${BASH_SOURCE[0]}")/.." rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || { echo "not a git repository" >&2; exit 2; }
ROOT="$(dirname "$ROOT")"
[ -f "$ROOT/workflow.env" ] && . "$ROOT/workflow.env"
SESSION="${SESSION:-work}"
STREAMS="${STREAMS:-}"
INTEGRATOR="${INTEGRATOR:-integrator}"
WT_DIR="${WT_DIR:-$(dirname "$ROOT")/$(basename "$ROOT")-wt}"
MODEL_DESIGN="${MODEL_DESIGN:-opus}"; MODEL_EXEC="${MODEL_EXEC:-sonnet}"
MAX_LOOPS="${MAX_LOOPS:-30}"; MAX_LOOP_MINUTES="${MAX_LOOP_MINUTES:-45}"
STALE_MINUTES="${STALE_MINUTES:-60}"; MIN_FREE_GB="${MIN_FREE_GB:-10}"
mkdir -p "$ROOT/.locks" "$ROOT/logs"
# Where a stream works: the integrator in the main checkout, everyone else in a worktree on ws/<stream>.
wt_of() { if [ "$1" = "$INTEGRATOR" ]; then echo "$ROOT"; else echo "$WT_DIR/$1"; fi; }
# A per-stream setting, e.g. setting_for AGENT_CMD my-stream -> $AGENT_CMD_my_stream or $AGENT_CMD.
setting_for() { local v="$1_${2//-/_}"; if [ -n "${!v+x}" ]; then echo "${!v}"; else echo "${!1:-}"; fi; }
is_stream() { case " $STREAMS " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
# Is a runner alive for this stream? (The runner writes its pid; probing the lock itself would race with the runner.)
runner_alive() { local p; p="$(cat "$ROOT/.locks/pid-$1" 2>/dev/null)" && [ -n "$p" ] && kill -0 "$p" 2>/dev/null; }
