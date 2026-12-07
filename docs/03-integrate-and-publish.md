# 3. Integrating and publishing

## Integrating

The integrator works in the main checkout. Each loop it looks at every `ws/<stream>` branch that moved, runs `scripts/premerge.sh <stream>` detached, and merges the commit recorded in `.locks/premerge-<stream>.ok`. When two streams' work does not fit together, it writes what broke at the top of the inbox of the stream that must change, and owns any change to `CONTRACT.md`.

Streams do not wait for a merge. A stream that needs another's commit takes it from that branch (`scripts/asks.sh` names it).

## Publishing

One stream pushes to the remote or deploys. That keeps credentials in one place, and it is also the easiest place for everything to queue. Three rules keep it moving:

1. **Publish what is ready, then take more in.** A publish under way does not absorb new merges. The next one does.
2. **Cap what one publish carries** (for example five changes, or thirty minutes of checks). Small publishes fail small.
3. **Say what is in it.** The publisher's status lists the commits in the publish it is preparing and the time it started, so other streams and the orchestrator can see what they are waiting for.

## Lanes

A stream whose change is self-contained (its own deploy target, nothing shared) can be given a lane: its own branch that deploys by itself, its own credentials on the allow-list, its own reads of the result. The stream then does its work end to end and tells the integrator afterwards. Use a lane when a stream's fixes keep waiting behind the publisher; do not use one for anything two streams share.

## Shared environments

A stream that changes something others use (a shared test instance, a shared setting) puts it back in the same loop if its step fails, and writes in its status what it changed and when. A proof is not a reason to leave something broken for the next stream.
