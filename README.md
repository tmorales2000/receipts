# Receipts

**A local-first research agent for US stocks, where every claim comes with a receipt.**

Ask a question about a company's stock: *What has it been doing? Why did it move on that day?
What's coming up? What changed in its latest filing?* Receipts answers from SEC filings and price
data, and checks every number, date, and statement against the evidence before you see it.
Claims it can't back up are removed, and it shows you what it removed.

> **Status: design phase.** Specs are written; code is not. See [docs/](docs/).

## What it does

- **Overview, explain a move, upcoming events, filing questions, what changed**, for one ticker at
  a time.
- **Point-in-time answers.** Ask "as of" any past date and Receipts only uses data that existed
  then.
- **Receipts.** Every claim links to the exact filing section, XBRL fact, or price data behind it.
- **Runs on your devices.** Apple Foundation Models on device and on Private Cloud Compute, or a
  local MLX model. No API keys for the model, no accounts, no telemetry.
- **Three front ends, one agent:** a Mac + iOS app with voice input, a CLI, and `receiptsd`, a
  local service with an HTTP and MCP interface.

## What it does not do

- No buy/sell/hold, price targets, entries, exits, or position sizing. It refuses.
- No brokerage connections, orders, or portfolios.
- No market-wide screening.
- No news (yet). v0.1 explanations come from filings and press-release exhibits.

## Design in brief

- **Tools compute, models reason.** Arithmetic, statistics, and retrieval are deterministic
  Swift. Models classify, select, and write.
- **Designed to the context window.** Metadata first, structured XBRL data second, targeted
  filing sections third. No step ever sends a whole filing to a model.
- **Bounded agency.** Fixed pipelines for most questions; a tool-choosing loop with hard limits
  only where it earns its keep.
- **Measured.** A Swift testbench scores retrieval, grounding, refusals, and cost separately,
  across models, on recorded data.

## Documentation

| Document | Covers |
|---|---|
| [docs/agent-spec.md](docs/agent-spec.md) | The agent: responsibilities, schemas, tools, pipelines, models, claim checker, service API |
| [docs/app-spec.md](docs/app-spec.md) | Mac + iOS app |
| [docs/testbench-spec.md](docs/testbench-spec.md) | Datasets, metrics, experiments, release gates |
| [docs/decisions/](docs/decisions/) | Architecture decision records |

## Requirements (planned)

macOS 27 / iOS 27, Apple Silicon, Xcode 27, an Apple Intelligence–capable device.

## License

[Apache License 2.0](LICENSE).

## Disclaimer

Receipts is a research tool, not investment advice. Filing data comes from SEC EDGAR. Verify
anything that matters against the original filings, which Receipts links to.
