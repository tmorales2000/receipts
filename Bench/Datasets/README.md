# Datasets

JSONL, one case per line. Formats in [testbench-spec.md §4](../../docs/testbench-spec.md).

Planned files: `retrieval.jsonl`, `catalysts.jsonl`, `grounding.jsonl` (with gold key facts),
`refusal.jsonl`, `asof_leakage.jsonl`, `injection.jsonl`, `material_events.jsonl`,
`judge_calibration.jsonl` (v0.1); `explain_move.jsonl`, `narration.jsonl` (v0.2);
`voice_tickers.jsonl` (v0.3).

**Held-out set:** not in this repo. It lives in the maintainer's local folder (default
`~/ReceiptsHeldout`), is run only at release time, and is never read during development
(testbench-spec §4.11). `heldout/` here is git-ignored in case it is placed locally.

Labeling rules: labels are created or verified by a human. Every case records `labeledBy` and
`verified`. Model-suggested labels are never committed unverified.
