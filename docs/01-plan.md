# 1. The plan

Fill this in before any stream starts. It is the source for the contract and the briefs. Keep it to two pages.

## Goal

What exists when this is finished, in two sentences a person outside the project would understand.

## Done means

Checkable statements. Each should be provable by running something.

- [ ] …

## Out of bounds

What must not happen whatever an agent thinks is helpful: environments not to touch, data not to use, things not to delete, spending limits. These become rules in `AGENTS.md` and behaviours in `CONTRACT.md`.

- …

## Who decides what

| Kind of decision | Who | How it reaches the streams |
|---|---|---|
| Anything irreversible, anything that costs money, anything outside the repository | the owner | `scripts/note.sh --owner`, with their words |
| Names and interfaces between streams | the integrator | `CONTRACT.md` |
| Everything inside one stream's directories | that stream | its status |

## Streams

Split by *what can be built and proven independently*, not by layer or by technology. Five or fewer to start.

| Stream | Goal in one line | Owns | Needs from | Credentials |
|---|---|---|---|---|
| `integrator` | merges the others, owns the contract | `CONTRACT.md`, `tests/` | everyone | none |
| `publisher` | the only one that pushes or deploys | `deploy/` | merged work | yes |
| `…` | | | | none |

A good stream: one page of brief; a definition of done a script can check; its own directories; at most two other streams it must talk to. If a stream waits on another for most of its work, they are one stream.

## Order

What must exist before the fan-out (usually: the contract, a skeleton that builds, the quick check for each directory) and what the first loop of each stream should achieve.

## Risks and what is unproven

What you are assuming. Each becomes a line in some stream's "static only" until proven.
