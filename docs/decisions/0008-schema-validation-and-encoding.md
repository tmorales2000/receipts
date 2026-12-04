# 0008 — Schema validation, JSON encoding, and Python tooling

**Status:** Accepted · **Date:** 2026-12-04 · **Phase:** 1

## Context

agent-spec §5 makes the JSON Schemas in `schemas/` normative and requires Swift types to
round-trip through them in tests. That needs a draft 2020-12 validator usable from `swift test`
with no network access (CLAUDE.md rule 7). Several encoding choices and some types §5 names but
does not define also had to be fixed before Phase 2 builds on them.

## Decision

### Validation

- **Vendored validator.** `Tests/ReceiptsCoreTests/SchemaValidation/JSONSchemaValidator.swift`
  (test target only, no package dependency). It implements exactly the keywords our schemas use:
  `$schema $id $ref $defs $comment title description default examples type properties required
  additionalProperties items enum const minimum maximum exclusiveMinimum minLength maxLength
  pattern format minItems maxItems oneOf anyOf`, with `format` limited to `date-time` (asserted).
- **Unsupported keywords fail hard.** Loading a schema that uses any other keyword anywhere, any
  other `format`, a nested `$id`, or a `$ref` that does not resolve throws at load time, so a
  schema can never depend on a rule the validator silently ignores. `JSONSchemaValidatorTests`
  proves this for `unevaluatedProperties`, `if`/`then`, `not`, `uniqueItems`, `allOf`,
  `patternProperties`, and `format: uri`. To use a new keyword, implement and test it first.
- **Independent cross-check.** `scripts/validate-schemas.py` uses Python `jsonschema` to check
  every schema against the 2020-12 metaschema and validate every example. It runs in CI and by
  hand, not in `swift test`. `date-time` is checked with a stdlib function, because `jsonschema`
  asserts it only with an optional extra installed.
- **One manifest.** `schemas/examples/manifest.json` maps each example to its schema pointer and
  Swift type. Both validators read it, and both fail if an example file is not listed.
- **`$id` is an identifier only.** Every `$id` is
  `https://github.com/tmorales2000/receipts/schemas/<file>`, and cross-file `$ref`s are
  relative. No validator ever fetches a `$id` or `$ref` over the network; references resolve
  only among the files in `schemas/`.

### Encoding (`ReceiptsJSON.encoder()` / `.decoder()`)

- **Dates** are RFC 3339 UTC with exactly three fractional digits (`2024-12-04T12:00:00.123Z`).
  The Swift decoder accepts only that form. The schemas say `format: date-time`, which is looser,
  so other clients are told the stricter form in `schemas/README.md`. Precision is whole
  milliseconds; encode/decode goes through integer milliseconds, so a date built from whole
  milliseconds round-trips exactly (`==`). Test samples and examples use only such dates, never
  `Date()`.
- **Intervals.** The spec writes `DateInterval`. Foundation encodes that as `{start, duration}`,
  so the schemas use `Interval { start, end }` and Swift uses `Interval`, with conversions to and
  from `DateInterval`.
- **Decimals** encode as JSON numbers (verified: `12345678901234.56` round-trips exactly).
- **Absent optionals** are omitted, never `null`. Optional schema properties are left out of
  `required`.
- **Strict objects.** Every object schema sets `additionalProperties: false`, so drift between a
  schema and its Swift type fails tests. Clients reading a later minor version should ignore
  unknown fields (agent-spec §11.5: minor versions add optional fields only).
- **`retain`** is optional in request envelopes with `default: true`; the Swift types decode an
  absent `retain` as `true`.

### Evidence and coverage rule

Every capability response (Brief, CatalystsResponse, EventsResponse, NarrateResponse) requires
`schemaVersion`, `coverage`, and `evidence`. `evidence` may be empty, and is non-empty exactly
when `claims` or `events` is non-empty. JSON Schema cannot express that link, so
`SchemaExamplesTests` asserts it, and the examples include a refused brief and an empty events
response. `Trace` is a record of a request, not a capability response. It carries
`schemaVersion` and `coverage` but no `evidence` (its steps list evidence IDs).

Schema version is `Receipts.schemaVersion` (`0.1.0`).

### Shapes for types §5 names but does not define

| Type | Shape |
|---|---|
| `SourceRef` | `provider`, `url?`, `accession?` (`##########-##-######`), `parameters?` (string map) |
| `CheckResult` | `structure`, `assertions`, `textConsistency`, `temporal`, `advice`: `CheckOutcome` (`passed`/`failed`/`skipped`); `support?`: `SupportVerdict` (`supported`/`unsupported`/`unclear`); `causation?`: `CheckOutcome` |
| `DroppedClaim` | `claim`, `reason`: `DropReason` (§8.1 reasons: `unknownEvidence`, `missingAssertion`, `assertionMismatch`, `unassertedValue`, `unsupported`, `unclear`, `causalOverreach`, `advice`), `detail?` |
| `Refusal` | `category`, `reason`, `alternatives` (at most 2) |
| `BriefRequest` | `query`, `profile?`, `retain` (§5.10 "Query + profile + retain") |
| `CallerFact` | `name`, `value?`, `date?` (at least one of the two), `unit?`, `description` |
| `NarrateStyle` | `oneSentence`, `short` |
| `ToolCallRecord` | `tool`, `arguments` (string map), `evidenceIDs`, `durationMs`, `error?` |
| `Totals` | `inputTokens`, `outputTokens`, `modelCalls`, `pccRequests`, `toolCalls`, `latencyMs` |
| `QuotaSnapshot` | `available`, `reason?`, `remaining?` |
| `Provenance` | `models` (`ModelRef { provider, id, version? }`), `osBuild`, `promptTemplateHashes`, `inferenceSettings`, `dataResponseHashes` (string maps), `requiresEntitlement` |
| `TraceStep` | §5.8 fields plus `estimatedTokens?` (the §5.8 token-count note) |
| `Trace` | §5.8 fields plus `schemaVersion` (it is returned by `GET /v1/traces/{id}`) |
| `NarrateRequest` | §5.7 fields plus `profile?`, like the other request envelopes |

Not expressed in the schemas (enforced in code): intent-specific `Query` fields (`question` for
`filingQuestion`), assertions required on numeric and date claims, and evidence IDs existing in
`evidence`. These would need `if`/`then` or cross-field rules the validator does not implement.

### Python tooling

- python3 (3.9 or later) and uv are **user-provided**, installed any way the user likes (pyenv,
  python.org, Homebrew, Xcode's python3). `scripts/check-setup.sh` verifies both.
- Stdlib-only scripts (`.claude/hooks/block_git_writes.py`, `scripts/tests/test_hooks.sh`
  helpers) keep `#!/usr/bin/env python3` or a bare `python3` found on `PATH`, and stay off uv.
- Scripts with third-party dependencies declare them in a PEP 723 inline header and run through
  `uv run` (e.g. `uv run scripts/validate-schemas.py`).
- Nothing invokes `/usr/bin/python3` directly. The repository has no `.python-version`, no
  requirements file, no virtual environment, and no pip instructions.

## Consequences

- No third-party Swift dependency for validation; the validator is about 250 lines we own and
  test. Adding a schema keyword means extending and testing the validator first.
- Two independent implementations agree on every schema and example before anything merges.
- Phase 2 builds on `Interval`, `SourceRef`, `EvidenceKind`, `Coverage`, `GapReason`, and
  `ReceiptsJSON` rather than `DateInterval` or ad hoc encoders.
