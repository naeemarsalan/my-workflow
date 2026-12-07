# 4. Claude Code workflows

Three steps of this template have a clear start and end, so they are also written as Claude Code workflow scripts in `.claude/workflows/`. A workflow fans out subagents from one script inside a Claude Code session and returns one result.

The streams themselves stay with `scripts/run-stream.sh`: they run for days, sleep until their inbox changes, take notes mid-run and can use any agent command. A workflow runs in the background of one session and is fixed once it starts.

| Workflow | When | Agents | Writes? | `args` |
|---|---|---|---|---|
| `plan-to-streams` | After `docs/01-plan.md` is filled in, before `scripts/launch.sh` | 5 + 2 per stream | Briefs, `CONTRACT.md`, the `STREAMS` line; commits nothing | `{repo, maxStreams?}` |
| `review-stream` | Before the integrator merges `ws/<stream>` | 5 + 1 per finding | No | `{repo, stream, base?}` |
| `tick` | On a timer, or "where are we" | 2 + 1 per stream that needs a look | No | `{repo}` |

`repo` is the absolute path of the repository.

## Running one

In a Claude Code session opened in the repository, ask for it by name:

```
run the plan-to-streams workflow with repo /abs/path/to/repo
run the review-stream workflow for stream api
run the tick workflow
```

Workflows start many agents, so Claude Code runs one only when you ask for a workflow in your own words.

## What each does

**`plan-to-streams`** Two agents split the plan into streams from different starting points (what can be proven alone; what is dangerous and should sit alone). A judge merges them. Then, per stream and without waiting for the others, one agent writes the brief and a second reviews and fixes it. Last, one agent fills in the contract and a critic lists what the plan asks for that no brief covers. Read the result, fix the gaps, commit, launch.

**`review-stream`** Five reviewers look at the branch's diff, one each for: staying in its lane, keeping the contract, correctness, claims in the status that the branch does not support, and anything sensitive. Each finding goes to a sceptic told to refute it. The result is a verdict (`merge`, `merge after fixes`, `do not merge`) with only the findings that survived.

**`tick`** One agent runs `scripts/overview.sh` and picks the streams that need a look (stopped, stale, blocked, done with open inbox items). One agent per such stream reads its log, commits and inbox to find what is actually true, and proposes one action. A last agent writes the report for the owner: at most three questions, each with a recommendation. The workflow changes nothing; you or the orchestrator session carry out the actions with `scripts/launch.sh` and `scripts/note.sh`.

## Limits

- The agents inherit the session's model. The cheap/strong split of the stream runner does not apply here.
- A workflow can be resumed only from the session that started it.
- `plan-to-streams` keeps at most `maxStreams` (default 6) and logs any it drops.
