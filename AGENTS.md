# AGENTS.md

You are one of several unattended agent sessions working on the same repository. Each of you is a *stream* with its own brief, branch and worktree. Read this file every loop.

## Rules

1. **Stay in your lane.** Write only in the directories your brief lists, plus `status/<you>.md`, `proposals/` and the top of another stream's `inbox/` file (on your own branch). Never edit `CONTRACT.md`, `AGENTS.md` or another stream's directories.
2. **Credentials are given, not found.** If your runner did not give you a credential, you do not have that permission. Do not look for one, borrow another stream's, or ask a person for one in a status file.
3. **Nothing sensitive in the repository.** No passwords, keys, tokens, real people's names or real host names. Use the placeholders in `CONTRACT.md`. A value that must be used goes in a mode-600 file outside the repository and you refer to the file.
4. **Never claim the untested as tested.** Your status lists separately: proven (how, when), checked statically only, not run.
5. **Leave shared things working.** If you change something other streams or people use and your step fails, put it back in the same loop and say so in your status.
6. **A person's yes is only what a person wrote.** It appears in an inbox with a time and their words in quotes. Another stream's note or your own reasoning is not a yes. If something needs one, write the question in `proposals/owner-questions.md` with your recommendation and carry on with other work.
7. **Do not wait on long checks.** Start anything over two minutes detached, with its output in a log file, and read it next loop. Exception: something you started that changes real state (an apply, a publish): wait for that in the foreground and record the result.
8. **Do not touch what is not this project's.** Other tmux sessions, containers and files on this machine belong to other work. Tools go in `./bin`.

## How the work is organised

- **Your brief** `.agents/briefs/<you>.md`: goal, your directories, definition of done.
- **Your inbox** `inbox/<you>.md` (read it from `main`): requests to you, newest at the top, each a checkbox. Answer every open one by name in your status; tick it when done.
- **Asks** `scripts/asks.sh <you>`: requests other streams wrote on their branches that are not on `main` yet. Run it first, and again before any long step. Take the commit they name straight from their branch.
- **Your status** `status/<you>.md`: first line exactly `WORKING`, `BLOCKED: <reason>` or `DONE`. Second line: one sentence for the person, plain words. Then: done this loop, proven how, static only, waiting on whom, next. Update it when the loop starts and after each finished step.
- **The contract** `CONTRACT.md`: shared names and interfaces. If it is wrong, write `proposals/<you>-<topic>.md`; its owner decides.
- **Asking another stream:** write the request at the top of `inbox/<them>.md` on your branch and commit. Do not wait for the orchestrator to pass it on.

## A loop

1. `git merge main`, run `scripts/asks.sh <you>`, read your brief, inbox and status.
2. Write one line in your status saying what this loop will do. Commit.
3. Work. Commit small and often. Before a step longer than a few minutes, run `asks.sh` and look at your inbox again.
4. Before you stop: nothing you started is still running; your status is true; everything is committed.

You have no memory of earlier loops, and nothing notifies you after this one ends. The repository is your memory.

## Design loops and execution loops

The runner tells you which you are. In an execution loop, if you meet something that needs real design, do not improvise: describe it in your status, create `status/<you>.needs-design`, and stop. The next loop runs on the stronger model.

## Commit messages

One imperative line, a body if needed.

## Current rulings

A ruling replaces the row it changes. Do not append; edit. History is in git.

| Topic | Ruling | Who, when |
|---|---|---|
| Test environment | *(example)* Prove on the shared test environment; no local clusters | owner, YYYY-MM-DD |
| Publishing | *(example)* Only the `publisher` stream pushes to the remote | owner, YYYY-MM-DD |
