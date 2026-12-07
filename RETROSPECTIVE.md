# Retrospective: what worked and what did not

From one run of this way of working: about five days, up to 28 streams at once on one build machine, three model families, one orchestrator session and one person steering. The work was a platform proof of concept (infrastructure as code, two clusters, pipelines, sign-in, certificates). Project details are left out on purpose; the lessons are about the harness.

Each lesson ends with what this template does about it.

## What worked

| What | Why it worked | In the template |
|---|---|---|
| **A worktree and a branch per stream** | Streams never fought over a working tree; a bad loop was one branch to throw away | `launch.sh` creates `ws/<stream>` worktrees |
| **The repository as the only memory** | Every loop started fresh and still picked up where the last one stopped, because brief, inbox and status were files | `run-stream.sh` prompt names the three files |
| **Status with a fixed first line** | `WORKING`, `BLOCKED: …`, `DONE` could be read by a script; the runner slept on `DONE` | `overview.sh`, `run-stream.sh` |
| **Asks across branches** | A request written on one stream's branch was seen by the other at once, without waiting for a merge | `asks.sh` |
| **Sleep until something changes** | Idle streams cost nothing; they woke on an inbox or ask change, not on a timer | `work_sig` in `run-stream.sh` |
| **A stronger model to design, a cheaper one to execute, with escalation** | Most loops are execution; a loop that made no commit handed the next one to the stronger model | `MODEL_DESIGN`, `MODEL_EXEC`, `needs-design` |
| **Credentials as an allow-list in the runner** | A stream without the environment file could not touch the cloud whatever it was told | `CRED_STREAMS` |
| **Park files and a STOP file** | Stopping at the end of a loop left no half-applied change | `park.sh` |
| **One lock per stream** | A second runner for the same stream refused to start | `flock` in `run-stream.sh` |
| **Decisions recorded with the person's words and the time** | Weeks of "who allowed this" were answered by one grep | `note.sh --owner`, `proposals/decided/` |
| **A contract file with one owner** | Names, ports and schemas were agreed once; changes went through a proposal | `CONTRACT.md` |
| **An orchestrator that only reads and writes notes** | It could not break anything, so it could run unattended | `docs/02-orchestrator.md` |

## What did not work

### 1. A stream read its inbox only when a loop started

A loop on the stronger model ran for two hours or more. A decision from the person sat unread for that long, and the only fix was to kill and restart the runner, three times in one afternoon.

**Template:** `MAX_LOOP_MINUTES` ends a loop after a set time (default 45). The prompt tells the agent to run `scripts/asks.sh` and re-read its inbox before any step that takes more than a few minutes. `note.sh --urgent` writes a file the runner checks between loops.

### 2. One publisher became the queue for everything

Only one stream was allowed to publish. It kept taking new merges into its next publish instead of pushing, and at one point six finished fixes had waited three hours behind it.

**Template:** the publisher's brief says *publish what is ready, then take more in*, with a cap on what one publish carries. Streams whose change is self-contained get a lane of their own (own branch, own deploy target) so they do not queue. See `docs/03-integrate-and-publish.md`.

### 3. Status files went stale, and the orchestrator reported from them

A stream three hours into one loop still showed a status from the start of it. Twice the orchestrator told the person "nothing published" when a publish had happened.

**Template:** `overview.sh` prints the age of each status and marks one older than `STALE_MINUTES`. The orchestrator guide says: read the real thing (the log, the cluster, the job) before saying something did or did not happen, and say which you read. The prompt asks for a one-line status update at the start of a loop and after each finished step, not only at the end.

### 4. Runners stopped silently after their last loop

A runner that used up its loops printed one line and sat at a shell. Stopped streams were found by polling every window.

**Template:** `overview.sh` lists stopped runners first. `run-stream.sh` writes `.locks/finished-<stream>` when it ends, so a watcher needs no screen scraping.

### 5. Weaker models did not answer questions put in their inbox

One stream merged its inbox three loops running and reported "no new asks" while three direct questions sat in it. It also issued a duplicate of something it should have issued once.

**Template:** inbox items are checkboxes (`- [ ]`) and the runner will not treat a stream as idle while one is open. The prompt requires each open item to be answered by name in the status. Put work that changes real things (issuing, applying, publishing) on the stronger model, or make the action idempotent.

### 6. The rules file grew by exceptions

Rules were added as dated notes at the bottom, and some reversed earlier ones (local test clusters allowed, then forbidden). A stream reading top to bottom met both.

**Template:** `AGENTS.md` has a fixed set of rules and a short "Current rulings" table where a ruling replaces the row it changes. History lives in git, not in the file.

### 7. Too many streams, and a copy of the runner for each

There were 28 windows and 17 near-identical runner scripts, one per stream and model family.

**Template:** one runner. The agent command and model are settings per stream in `workflow.env` (`AGENT_CMD_<stream>`). Start with five streams or fewer; add one only when its work is independent of the rest.

### 8. Open questions for the person piled up

Six or seven unanswered questions were repeated every half hour. The important one was lost among them.

**Template:** `proposals/owner-questions.md` holds the open questions, each with a recommendation and what happens if nobody answers. The orchestrator raises at most three, most blocking first, and takes the recommended default on anything reversible.

### 9. The orchestrator's state lived in its own prompt

The loop carried its whole state as a growing block of text passed from one wake-up to the next. It was long, and facts in it went out of date.

**Template:** the orchestrator keeps `status/orchestrator.md` like any stream and its loop prompt stays short: "read your status file, run `overview.sh`, act, update the file".

### 10. A proof left a shared test instance broken for hours

A stream changed a shared instance to demonstrate an upgrade, the first step failed, and the instance showed as broken for over two hours while the fix waited on a publish.

**Template:** rule in `AGENTS.md`: a stream that changes something shared puts it back in the same loop if its step fails, and says so in its status.

### 11. The long pre-merge check was treated as a gate

It took over ten minutes and streams waited for it in the foreground.

**Template:** `premerge.sh` runs detached and records a result file. Only a stream's own quick check runs before a push.

### 12. Assumptions about the setup were acted on before being read

A network setting was applied to the wrong place first because the topology was assumed, not looked up. Scripts for an operating system nobody had on hand went through eight versions by pasting errors back and forth.

**Template:** orchestrator guide: read the current state before changing it, and name what you could not test. A script for a platform you cannot run carries a visible "not run on X" line until someone has run it.

### 13. Things outside the harness failed without telling anyone

A stray 1 TB sparse file in a repository hung a scheduled sync for three hours. A monitoring component restarted 22 times before it was noticed.

**Template:** `overview.sh` checks free disk and the age of any file you list in `WATCH_FILES` (a sync log, a heartbeat). Ignore core dumps in `.gitignore`.

### 14. Secrets and real names arrived through chat

Tokens were pasted into the conversation, and a real person's name was needed by a stream.

**Template:** rule: secrets and real names go into a mode-600 file outside the repository, and notes refer to the file. A pasted token is listed for rotation.

## Numbers worth remembering

- A fresh loop on the stronger model: often 60 to 180 minutes. On the cheaper ones: 5 to 15.
- A decision reached a mid-loop stream only after a restart.
- The longest a finished fix waited behind the single publisher: about three hours.
- Streams that stopped unnoticed in one afternoon: five.
