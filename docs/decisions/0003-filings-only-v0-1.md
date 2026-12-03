# 0003 — Filings-based explanations in v0.1 (no news)

**Status:** Accepted, amended by [0004](0004-v0-1-edgar-only-scope.md) · **Date:** 2026-12-02

## Context

SEC EDGAR is free, authoritative, timestamped (acceptance time), and point-in-time friendly.
Free news sources are patchy, rate-limited, and hard to timestamp reliably.

## Decision

v0.1 uses SEC filings (metadata, sections, exhibits such as 8-K Ex. 99.1, XBRL facts) and daily
price bars. A `NewsProvider` protocol is reserved but not implemented. Briefs state
"filings-based" in their limitations.

## Consequences

- Moves with no filing-based cause get an honest "no filing explains this" answer.
- Upcoming earnings dates are estimated from prior earnings-release cadence and marked
  `estimated` with a confidence, unless a filing states the date.
