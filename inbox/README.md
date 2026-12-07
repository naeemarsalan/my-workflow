# Inboxes

`inbox/<stream>.md` holds requests to a stream, newest at the top, each a checkbox (`- [ ]`). A stream reads its inbox from `main` at the start of every loop and before any long step, answers each open item by name in its status, and ticks it when done.

- The orchestrator writes with `scripts/note.sh <stream> "<text>"` (`--owner` for a decision of the person, with their words quoted; `--urgent` to end the stream's current loop so it reads the note now).
- A stream writes to another stream's inbox on its own branch; `scripts/asks.sh` shows it to the other stream before any merge.
