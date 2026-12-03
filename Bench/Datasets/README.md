# Datasets

JSONL, one case per line. Formats in [testbench-spec.md §4](../../docs/testbench-spec.md).

Planned files: `retrieval.jsonl`, `catalysts.jsonl`, `explain_move.jsonl`, `grounding.jsonl`,
`refusal.jsonl`, `asof_leakage.jsonl`, `injection.jsonl`, `voice_tickers.jsonl`.

Labeling rules: labels are created or verified by a human. Every case records `labeledBy` and
`verified`. Model-suggested labels are never committed unverified.
