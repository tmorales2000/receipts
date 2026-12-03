# 0005 — Event types, not impact ratings

**Status:** Accepted · **Date:** 2026-12-03

## Context

Spec 0.1 assigned each material event a fixed severity (`routine`, `notable`, `disruptive`) by
event type. Severity depends on the reader's purpose and on facts a type cannot capture (an
acquisition's size relative to the company, an offering's size relative to market cap). A fixed
rating would be presented as knowledge when it is a policy choice.

## Decision

`MaterialEvent` reports what happened: `type` (deterministic from filing metadata), the filing's
form and items, stated `facts` (amounts, ratios), and a checked one-sentence summary. It carries
no severity or impact field. Consumers apply their own policy.

## Consequences

- Clients that want prioritization write it themselves, using `type` and `facts`.
- The app may still group events for display, but labels describe the event type, not predicted
  impact.
