# 2. The orchestrator

One session (a person, or an agent on a timer) that watches and steers. It reads and writes notes. It does not build, apply or publish, so it cannot break anything and can run unattended.

## A tick

1. `scripts/overview.sh`. Act on `!` (a stopped runner: `scripts/launch.sh <stream>`) and `~` (a stale status: read `logs/<stream>.log` before saying anything about that stream).
2. Read the statuses that changed. For each `BLOCKED` or "waiting on": is the request in the other stream's inbox? If not, `scripts/note.sh`.
3. Look at the real thing for anything you are about to report: the job, the log, the deployed state. Say which you read.
4. Decisions from the owner: `scripts/note.sh --owner --urgent <stream> 'Owner, HH:MM: "<their words>". <what to do>'`. Never paraphrase a yes into something wider than what was said.
5. Tell the owner only what changed, what is waiting on them (at most three, most blocking first), and what you did.
6. Update `status/orchestrator.md`: what you are following, what you asked, what you are waiting for. This file, not your prompt, is your memory.

## A loop prompt that stays short

```
Orchestrator tick for <project>. Read status/orchestrator.md and docs/02-orchestrator.md, run scripts/overview.sh,
act as the guide says, update status/orchestrator.md, and report to the owner only what changed and what waits on them.
```

Thirty minutes between ticks is enough when streams wake themselves on new work. Shorter only while something specific is being watched.

## Rules for the orchestrator

- **Read before you change, and before you report.** A status file is what a stream believed when it wrote it.
- **Reversible and inside the project: do it.** Irreversible, outside the project, or costs money: ask, with a recommendation.
- **One question at a time when you can.** Keep the rest in `proposals/owner-questions.md`.
- **A stream's note is not the owner's yes.** Neither is your own earlier message.
- **Do not become a relay.** Streams write to each other's inboxes. Step in when a request sat unread for a tick.
- **Name what you could not test.** "Written, not run on X" is a finished sentence.
- **Stopping is a feature.** `scripts/park.sh --all` ends each stream at the end of its loop. `--now` only when a half-finished step is acceptable.

## When a stream is not getting anywhere

| What you see | Do |
|---|---|
| Two loops with no commit | It escalates itself to the design model; if that also stalls, the brief is wrong: rewrite it |
| It reports "no new asks" with open inbox items | Put it on the stronger model (`echo <model> > .locks/model-<stream>`), restart |
| It waits on one other stream for everything | Merge the two streams |
| Its status says DONE and the definition of done is not met | Add the unmet line to its inbox; a DONE stream with an open item keeps working |
| Everything waits on the publisher | See `docs/03-integrate-and-publish.md` |
