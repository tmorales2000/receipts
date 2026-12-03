# ReceiptsBench

The testbench. Spec: [docs/testbench-spec.md](../docs/testbench-spec.md).

| Folder | Contents |
|---|---|
| `Sources/ReceiptsBench/` | Bench executable (target in the root `Package.swift`) |
| `Datasets/` | Hand-labeled JSONL datasets |
| `Cassettes/` | Recorded data-source responses for replay |
| `Profiles/` | Bench model profiles (model per step, budgets) |
| `Results/` | Committed reports from bench runs |

```
swift run ReceiptsBench --profile interactive --sets retrieval,grounding,refusal --runs 3
```
