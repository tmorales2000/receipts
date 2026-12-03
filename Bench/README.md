# ReceiptsBench

The testbench. Spec: [docs/testbench-spec.md](../docs/testbench-spec.md).

| Folder | Contents |
|---|---|
| `Sources/ReceiptsBench/` | Bench executable (target in the root `Package.swift`); default profile `local` |
| `PCCHost/` | Signed macOS app for Private Cloud Compute experiments (created in Phase 6 if the PCC entitlement is granted; agent-spec §6.5) |
| `Datasets/` | Hand-labeled JSONL datasets |
| `Cassettes/` | Recorded data-source responses for replay |
| `Profiles/` | Bench model profiles (model per step, budgets) |
| `Results/` | Committed reports from bench runs |

```
swift run ReceiptsBench --sets retrieval,grounding,refusal --runs 3     # profile: local
```
