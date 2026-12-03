# 0006 — Coverage status on every response

**Status:** Accepted · **Date:** 2026-12-03

## Context

An empty list of events can mean "none occurred", "the source was unreachable", "some filings
failed to load", or "the processing budget ran out". Clients that act on emptiness, such as
clearing previously known events, need to tell these apart.

## Decision

Every response carries `coverage { status: complete | partial | unavailable, window,
sourcesChecked, gaps }` (agent-spec §5.9). `complete` is reported only when every required source
was reached and every relevant item in the window was processed. Upstream failures return a normal
response with `partial` or `unavailable` coverage, so clients handle a single shape.

## Consequences

- Coverage honesty is a release gate (100%), tested by injecting gaps into cassettes.
- Briefs with incomplete coverage are at most `.partial`.
