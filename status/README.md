# Statuses

`status/<stream>.md` is a stream's report, written by the stream on its own branch.

```
WORKING | BLOCKED: <reason> | DONE
For the owner: one plain sentence.
## This loop        what it set out to do, updated after each finished step
## Proven           what, how, when
## Static only      checked without running
## Waiting on       whom, for what (also written in their inbox)
## Next
```

`scripts/overview.sh` reads the first line and the file's age. A `WORKING` status older than `STALE_MINUTES` is marked stale: read the stream's log before reporting from it.
