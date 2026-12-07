# Brief: <stream>

One page. If it does not fit, the stream is too big: split it.

## Goal

One or two sentences a person outside the project would understand.

## Your directories

- `<dir>/` (you own it)
- May also edit: *(only if truly needed; name exact paths and why)*

## Definition of done

Each line must be checkable by running something. When all are true, write `DONE`.

- [ ] …
- [ ] …

## Credentials

None. *(Or: named in `CRED_STREAMS`; what it may do with them and what it must ask first.)*

## How you prove your work

The quick check (`make -C <dir> check`, under two minutes) and where the real proof happens (which environment, by which road).

## Depends on / provides

- Needs from `<other>`: …
- Provides to `<other>`: … (see `CONTRACT.md`, "Interfaces")

## Out of bounds

What this stream must not do even if it looks helpful.
