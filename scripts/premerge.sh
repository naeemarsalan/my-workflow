#!/usr/bin/env bash
# premerge.sh <stream>: would ws/<stream> merge into main, and does its check pass on the result?
# Works in a throwaway worktree on ONE fixed commit; changes nothing on main. On success records the commit in
# .locks/premerge-<stream>.ok. Bookkeeping for the merge, not a gate for the stream's work: run it detached,
#   nohup scripts/premerge.sh api > logs/premerge-api.log 2>&1 &
set -uo pipefail
. "$(dirname "$0")/lib.sh"
S="${1:?usage: premerge.sh <stream>}"
SHA="$(git -C "$ROOT" rev-parse "ws/$S")" || exit 2
OK="$ROOT/.locks/premerge-$S.ok"; : > "$OK"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/premerge-$S-XXXX")"
trap 'git -C "$ROOT" worktree remove --force "$TMP" >/dev/null 2>&1; rm -rf "$TMP"' EXIT
git -C "$ROOT" worktree add -q --detach "$TMP" main || exit 2
cd "$TMP" || exit 2
if ! git merge -q --no-edit "$SHA" >/dev/null 2>&1; then
  echo "PREMERGE $S: $SHA does not merge cleanly:"; git diff --name-only --diff-filter=U; exit 1
fi
# Stay in your lane: PREMERGE_OWN_<stream> in workflow.env is a regex of the paths the stream may touch.
OWN="$(setting_for PREMERGE_OWN "$S")"
if [ -n "$OWN" ]; then
  BAD="$(git diff --name-only main "$SHA" | grep -Ev "^(status/$S\.|proposals/|inbox/)" | grep -Ev "$OWN" || true)"
  [ -n "$BAD" ] && { echo "PREMERGE $S: outside its lane:"; echo "$BAD"; exit 1; }
fi
# The check: PREMERGE_CHECK_<stream> or PREMERGE_CHECK in workflow.env (a command run in the merged tree).
CHECK="$(setting_for PREMERGE_CHECK "$S")"
if [ -n "$CHECK" ] && ! bash -c "$CHECK"; then echo "PREMERGE $S: check failed: $CHECK"; exit 1; fi
echo "$SHA" > "$OK"; echo "PREMERGE $S: OK at $SHA"
