---
name: receipts-phase1
description: Phase 1 — JSON Schemas, Swift types, round-trip tests, CI, remaining phase commands
disable-model-invocation: true
---

# Phase 1: Schemas, types, CI

Reference: docs/agent-spec.md §5 (schemas, incl. §5.9 Coverage and §5.10 envelopes), §3.2 (layout), §14 (phases).

## Pre-flight
- Phase 0 checklist passed.
- Read agent-spec.md §5 in full.

## Steps
1. Write JSON Schemas (draft 2020-12) in `schemas/`: query, evidence, coverage, brief (incl.
   claim, assertion, dropped claim, explanation kind, refusal), catalyst-event, material-event
   (incl. EventType from §5.6), narrate (request + response), trace (incl. provenance), and the
   request/response envelopes in §5.10 (catalysts, events). Each top-level response schema
   requires `schemaVersion` and `coverage`; every response with claims requires `evidence`.
2. Write matching Swift types in `Sources/ReceiptsCore/Schemas/`, `Codable` + `Sendable`.
   Dates encode as ISO 8601 with fractional seconds; decimals encode as JSON numbers.
3. Add `Tests/ReceiptsCoreTests/SchemaRoundTripTests.swift`: for each type, encode a populated
   example, validate it against its JSON Schema, decode, and compare. Use a small schema
   validator dependency or a vendored one; record the choice in docs/decisions/.
4. Add example JSON documents under `schemas/examples/` (one per schema). Tests validate them.
5. Generate `.claude/skills/receipts-phase2/SKILL.md` … `receipts-phase11/SKILL.md` from
   `.claude/templates/phase-skill.md`, one per row of agent-spec.md §14, with steps drawn from the
   referenced sections and a test checklist that matches the row's "Done when". Keep
   `disable-model-invocation: true` in every phase skill.
6. CI: confirm a GitHub-hosted macOS runner image with Xcode 27 exists. If yes, set the runner
   label in `.github/workflows/ci.yml` and enable push/pull_request triggers. If not, record that
   in docs/decisions/ and leave CI on manual dispatch.

## Test checklist
- [ ] `swift build` succeeds with no warnings in ReceiptsCore
- [ ] `swift test` passes, including round-trip tests for every schema
- [ ] Every file in `schemas/examples/` validates against its schema
- [ ] Every response example includes `coverage`; every example with claims includes `evidence`
- [ ] Phase skills 2–11 exist, each with `disable-model-invocation: true`, and reference the right spec sections
- [ ] CI status recorded (enabled, or decision record explaining why not)

## Done
Report: 'Phase 1 complete. All tests passed.' or list failures.

## Commit
When the checklist passes, follow the commit-plan skill: propose commits and messages for the
maintainer. Do not stage, commit, or push.
