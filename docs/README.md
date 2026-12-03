# Receipts documentation

| Document | Covers |
|---|---|
| [agent-spec.md](agent-spec.md) | The agent: responsibility, non-goals, schemas, tools, pipelines, model routing, context budgets, claim checker, `receiptsd` API, build phases |
| [app-spec.md](app-spec.md) | Mac + iOS SwiftUI app with voice input |
| [testbench-spec.md](testbench-spec.md) | Swift testbench: datasets, metrics, experiments, release gates |
| [development-setup.md](development-setup.md) | Building from source; xcconfig files, entitlements, and where personal settings live |
| [decisions/](decisions/) | Architecture decision records (ADRs): Swift-first, bounded agent, filings-only, v0.1 scope, event types not impact, coverage on every response, PCC optional |

Specs are written for both people and coding agents. Change the spec first, then the code. Any
significant design change gets a decision record.
