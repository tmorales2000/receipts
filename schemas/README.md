# Schemas

JSON Schema (draft 2020-12) definitions for every data contract the agent exposes. **These files
are normative:** Swift types in `Sources/ReceiptsCore/Schemas/` must round-trip through them
(enforced by tests), and they are published as release assets for non-Swift clients.

Written in Phase 1 (agent-spec.md §5):

| File | Type (root first, then `$defs`) |
|---|---|
| `query.schema.json` | Query; Intent |
| `evidence.schema.json` | Evidence; EvidenceKind, SourceRef, TypedValue, Interval |
| `coverage.schema.json` | Coverage; CoverageStatus, SourceCheck, CoverageGap, GapReason |
| `brief.schema.json` | Brief; BriefRequest, BriefStatus, Claim, ClaimKind, Assertion, CheckResult, CheckOutcome, SupportVerdict, DroppedClaim, DropReason, ExplanationKind, Refusal |
| `catalyst-event.schema.json` | CatalystEvent |
| `material-event.schema.json` | MaterialEvent; EventType |
| `catalysts.schema.json` | `$defs` only: CatalystsRequest, CatalystsResponse |
| `events.schema.json` | `$defs` only: EventsRequest, EventsResponse |
| `narrate.schema.json` | `$defs` only: NarrateRequest, NarrateResponse, CallerFact, NarrateStyle (v0.2) |
| `trace.schema.json` | Trace; TraceStep, ToolCallRecord, Totals, QuotaSnapshot, Provenance, ModelRef |

Every top-level response carries `schemaVersion` (semver, currently `0.1.0`) and `coverage`.
Capability responses (Brief, CatalystsResponse, EventsResponse, NarrateResponse) always carry
`evidence`, which may be empty, and is non-empty exactly when `claims` or `events` is. Minor
versions add optional fields only; breaking changes bump the major version.

## Conventions

Details and reasons are in `docs/decisions/0008-schema-validation-and-encoding.md`.

- Each `$id` is `https://github.com/tmorales2000/receipts/schemas/<file>`. It is an identifier only.
  References resolve among these files, and no validator fetches anything over the network.
- Objects are strict (`additionalProperties: false`). Clients reading a later minor version
  should ignore fields they do not know.
- Dates are RFC 3339 UTC with exactly three fractional digits, e.g. `2024-12-04T12:00:00.123Z`.
  Time intervals are `{ "start", "end" }`.
- Decimals are JSON numbers. Absent optional fields are omitted, never `null`.
- Only these keywords are used: `$schema $id $ref $defs $comment title description default
  examples type properties required additionalProperties items enum const minimum maximum
  exclusiveMinimum minLength maxLength pattern format(date-time) minItems maxItems oneOf anyOf`.
  The test validator refuses to load a schema that uses any other keyword.

## Examples

`examples/` holds one or more examples per schema. `examples/manifest.json` (not itself an
example) maps each file to the schema it must validate against and the Swift type it decodes
into. Examples are synthetic: SEC-style accession numbers and EDGAR URLs, no price data, no
personal data.

## Checking

- `swift test`: validates every Swift type and every example with the vendored validator, and
  round-trips them through the Swift types.
- `uv run scripts/validate-schemas.py`: checks every schema against the 2020-12 metaschema and
  validates every example with Python `jsonschema` (an independent implementation). It needs
  python3 3.9 or later and uv (docs/development-setup.md §1). Run it whenever a schema changes; CI
  runs it too.
