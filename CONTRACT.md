# CONTRACT: shared names and interfaces

Owned by the `integrator` stream. Every stream reads it each loop and none but the owner edits it. To change it, write `proposals/<stream>-<topic>.md`.

Keep it to what two or more streams must agree on. Anything only one stream cares about belongs in that stream's directory.

## Repository layout and owners

| Path | Owner stream | What |
|---|---|---|
| `api/` | `api` | *(example)* |
| `web/` | `web` | *(example)* |
| `deploy/` | `publisher` | *(example)* |

## Fixed names

| Thing | Name | Notes |
|---|---|---|
| Test host | `app.example.test` | never a real host name |
| Test tenant | `cust-alpha`, `cust-bravo` | never a real customer |

## Interfaces between streams

For each: who provides it, who uses it, the exact shape, and how to check it.

| Interface | Provider | Users | Shape | Check |
|---|---|---|---|---|
| *(example)* `GET /health` | `api` | `web`, `deploy` | `200 {"ok":true}` | `make -C api check` |

## Behaviours every stream must keep

Things that must stay true whatever a stream changes. Write each so a script could test it.

- *(example)* Nothing listens on a public address.
- *(example)* No secret value appears in a log.

## Checks

| Check | Command | How long | Who runs it |
|---|---|---|---|
| A stream's own quick check | `make -C <dir> check` | under 2 min | the stream, before a push |
| The whole thing | `scripts/premerge.sh <stream>` | long | detached; the integrator reads the result |
