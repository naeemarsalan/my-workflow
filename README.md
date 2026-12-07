# my-workflow

A template for taking a piece of work from a written plan to many unattended coding agents working in parallel, each in its own git worktree, steered by one orchestrator and one person.

It is plain shell, git and tmux. The agent is a command you choose (`AGENT_CMD` in `workflow.env`), so it works with any CLI agent that takes a prompt and exits.

## The flow

| Step | What you produce | File |
|---|---|---|
| 1. Plan | What "done" means, what is out of bounds, the streams | [`docs/01-plan.md`](docs/01-plan.md) |
| 2. Contract | Names and interfaces the streams share | [`CONTRACT.md`](CONTRACT.md) |
| 3. Briefs | One page per stream: goal, own directories, definition of done | [`.agents/briefs/`](.agents/briefs/_template.md) |
| 4. Fan out | One tmux window and one worktree per stream | `scripts/launch.sh` |
| 5. Steer | Notes into inboxes, read statuses, restart stopped streams | [`docs/02-orchestrator.md`](docs/02-orchestrator.md) |
| 6. Integrate | Merge stream branches, publish from one place | [`docs/03-integrate-and-publish.md`](docs/03-integrate-and-publish.md) |
| 7. Stop | Park every stream at the end of its loop | `scripts/park.sh --all` |

Steps 3, 5 and 6 can also be run as Claude Code workflows (`plan-to-streams`, `tick`, `review-stream`): see [`docs/04-workflows.md`](docs/04-workflows.md). The streams themselves stay with the shell runner.

Read [`RETROSPECTIVE.md`](RETROSPECTIVE.md) first. Every rule in this template is there because its absence cost time on a real run.

## How it works in one minute

- **Each stream is a loop.** `scripts/run-stream.sh <stream>` starts the agent with a fresh context, lets it work, and starts it again. The agent has no memory between loops; the repository is its memory.
- **Three files per stream carry the state.** `.agents/briefs/<stream>.md` (what to build, never changes mid-run without a note), `inbox/<stream>.md` (requests to it, newest at the top), `status/<stream>.md` (its report; first line is `WORKING`, `BLOCKED: <reason>` or `DONE`).
- **Streams talk through inboxes, not through the orchestrator.** A stream writes a request at the top of another stream's inbox on its own branch; `scripts/asks.sh` shows it to the other stream before any merge.
- **A stream sleeps when there is nothing new** and wakes when its inbox or its asks change.
- **Credentials are an allow-list.** Only streams named in `CRED_STREAMS` get the environment file; every other stream runs without it.
- **The person decides, in their own words.** A decision goes into an inbox with the time and the quoted words. Nothing a stream or the orchestrator writes counts as the person's yes.

## Quick start

```bash
cp workflow.env.example workflow.env      # set STREAMS, AGENT_CMD, paths
$EDITOR docs/01-plan.md CONTRACT.md       # write the plan and the contract
scripts/new-stream.sh api                 # brief, inbox, status for a stream (repeat)
git add -A && git commit -m "Plan, contract, briefs"
scripts/launch.sh                         # fan out: one tmux window per stream
scripts/overview.sh                       # who is working, idle, stopped, stale
scripts/note.sh api "Owner, 14:10: \"use option A\". Do X."   # steer
scripts/park.sh --all                     # stop at the end of each stream's loop
```

Try it without an agent: `AGENT_CMD='scripts/fake-agent.sh' scripts/launch.sh` runs every stream with a stand-in that only writes its status.

## Layout

```
workflow.env.example     settings: streams, agent command, credentials allow-list, loop limits
AGENTS.md                rules every stream reads every loop
CONTRACT.md              shared names and interfaces; one owner
.agents/briefs/          one brief per stream
inbox/  status/          requests to a stream; a stream's report
proposals/  decided/     a stream's proposal; what was decided, with the reason
scripts/                 launch, run-stream, asks, note, overview, park, premerge, new-stream
docs/                    plan template, orchestrator guide, integration guide
.claude/workflows/       Claude Code workflow scripts for the bounded steps
```

## What this template does not do

It does not sandbox the agent, review its work for you, or keep secrets out of a prompt you paste one into. `AGENT_CMD` usually runs with permission prompts off; give each stream only the directories and credentials it needs, and run it on a machine you can afford to have changed.
