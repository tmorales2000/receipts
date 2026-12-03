# 0007 — Private Cloud Compute is optional; `local` is the default profile

**Status:** Accepted · **Date:** 2026-12-03 · **Amends:** 0001

## Context

Apple requires a managed entitlement to develop with Private Cloud Compute, not only to ship:
builds without it fail when the PCC model is constructed. Eligibility requires the App Store Small
Business Program and fewer than 2 million first-time downloads. Testing is supported via TestFlight
and ad hoc distribution, and PCC does not currently work in simulators.

So anyone who builds this repo with their own developer team gets PCC only if their team holds the
entitlement, and SwiftPM command-line tools (`receipts`, `receiptsd`, `ReceiptsBench`) are assumed
unable to use it at all.

## Decision

- New `local` profile (on-device Foundation Model + MLX) is the default for the CLI and the
  testbench. `receiptsd` keeps `batch-local`. The signed app defaults to `interactive`.
- PCC is an optional provider. A missing entitlement, ineligible device, simulator, or quota limit
  removes or skips it, with the reason recorded in the trace and the brief's limitations.
- v0.1 release gates are measured on `local`, so the published benchmark is reproducible from a
  fresh clone with no entitlement and no API keys.
- PCC experiments run through `Bench/PCCHost`, a small app signed with the maintainer's
  entitlement; their results are labeled as requiring it.

## Consequences

- The public project's headline results do not depend on access most readers lack.
- MLX model quality matters more for v0.1; E2 compares MLX candidates against the on-device model.

## Entitlement status

| Date | Event |
|---|---|
| | Requested |
| | Granted / declined |
