# 0001 — Swift-first, local-first

**Status:** Accepted, amended by [0007](0007-pcc-optional.md) · **Date:** 2026-12-02

## Context

The agent needs three front ends: a Mac + iOS app, a CLI, and a local service for non-Swift
clients. Apple Foundation Models (macOS/iOS 27) provide an on-device model and a larger Private
Cloud Compute model behind one `LanguageModel` protocol, with tool calling and guided generation,
and allow other providers to conform to the same protocol.

## Decision

Implement the agent once, in Swift, as a package (`ReceiptsKit`) linked by all front ends.
Default to Foundation Models (on-device, then PCC). Add a local MLX provider conforming to
`LanguageModel` for offline and batch use. Non-Swift clients use `receiptsd` over HTTP or MCP.

## Consequences

- One implementation; the iOS app runs the full agent with no server of ours.
- Batch callers cannot rely on PCC (per-user daily quota); they use on-device + MLX.
- Python evaluation tooling is not the default; the testbench is Swift. Apple's Python SDK for
  Foundation Models remains an option for ad hoc analysis.
- Open: whether a command-line service can use PCC (agent-spec Q1).
