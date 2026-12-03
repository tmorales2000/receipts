# Cassettes

Recorded data-source responses. The bench runs in replay mode: a cache miss fails the run instead
of reaching the network.

| Source | Committed? | Why |
|---|---|---|
| SEC EDGAR (submissions, archives, XBRL) | Yes, under `edgar/` | U.S. government data, freely reusable |
| Price providers | **No.** Kept under `prices/` (git-ignored) | Provider terms may prohibit redistribution |

Because price cassettes are local, a fresh clone can run EDGAR-only cases immediately. Cases that
need price data require recording with your own provider key first:

```
swift run ReceiptsBench --record --sets explain_move
```

Unit tests never use cassettes from `prices/`; they use small synthetic price fixtures in
`Tests/`.
