# Schemas

JSON Schema (draft 2020-12) definitions for every data contract the agent exposes. **These files
are normative:** Swift types in `Sources/ReceiptsCore/Schemas/` must round-trip through them
(enforced by tests), and they are published as release assets for non-Swift clients.

Written in Phase 1 (agent-spec.md §5):

| File | Type |
|---|---|
| `query.schema.json` | Query |
| `evidence.schema.json` | Evidence, TypedValue |
| `coverage.schema.json` | Coverage, SourceCheck, CoverageGap |
| `brief.schema.json` | Brief, Claim, Assertion, DroppedClaim, ExplanationKind, Refusal |
| `catalyst-event.schema.json` | CatalystEvent |
| `material-event.schema.json` | MaterialEvent, EventType |
| `catalysts.schema.json` | CatalystsRequest, CatalystsResponse |
| `events.schema.json` | EventsRequest, EventsResponse |
| `narrate.schema.json` | NarrateRequest, NarrateResponse (v0.2) |
| `trace.schema.json` | Trace, TraceStep, Provenance |

Every top-level response carries `schemaVersion` (semver) and `coverage`, and every response with
claims carries the `evidence` they cite. Minor versions add optional fields
only; breaking changes bump the major version.
