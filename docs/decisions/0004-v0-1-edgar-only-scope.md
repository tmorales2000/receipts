# 0004 — v0.1 is EDGAR-only; staged releases

**Status:** Accepted · **Date:** 2026-12-03 · **Amends:** 0003

## Context

The full design covers eight capabilities, three model providers, a CLI, a local service, a Mac +
iOS app, and a testbench. Shipping all of it before the first release delays showing the core
work (grounded answers, claim verification, evaluation) and pulls third-party price-data licensing
into the first release.

## Decision

Four releases:

| Release | Contents |
|---|---|
| v0.1 | ReceiptsKit, SEC EDGAR only: filing question, what changed, upcoming events, catalyst list, material events scan; claim checker; refusals; CLI; testbench v1 |
| v0.2 | Price data; overview, explain a move, narrate; `receiptsd`; model comparison (E2) |
| v0.3 | Mac + iOS app with voice |
| v0.4 | Core AI provider, more providers, expanded evaluation |

## Consequences

- v0.1 needs no API keys; anyone with a supported Mac can run it.
- ADR 0003's price-bar usage and "explain a move" behavior move to v0.2.
- Bench cassettes for v0.1 are all public-domain EDGAR data, so the full v0.1 bench is reproducible
  from a fresh clone.
