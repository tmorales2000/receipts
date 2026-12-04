---
name: receipts-phase0
description: Phase 0 — confirm the development machine is ready, record optional accounts, and mark the project's starting point
disable-model-invocation: true
---

# Phase 0: Starting point

Phase 0 runs once in the project's history. It confirms the maintainer's machine is ready (using
the same check every contributor uses), records the status of optional accounts, and tags the
starting point. Machine setup itself is not a phase: on other machines, or for other
contributors, `scripts/check-setup.sh` (or `/receipts-setup`) is the whole story.

Reference: docs/agent-spec.md §14 (Phase 0); docs/development-setup.md; ADRs 0004, 0007.

## Pre-flight
- If the tag `phase-0-done` already exists (`git tag -l phase-0-done`), Phase 0 is complete.
  Tell the maintainer, offer to run the receipts-setup skill instead, and stop.

## Steps
1. **Machine check.** Follow the receipts-setup skill: run `scripts/check-setup.sh`, help fix any
   FAIL, and rerun until every required check passes.
2. **Optional items.** Ask the maintainer the status of each (done / started / deferred). None
   blocks Phase 0:
   - PCC entitlement (Apple Developer Program, Small Business Program, entitlement request). If
     a date is given, add it to the "Entitlement status" table in
     `docs/decisions/0007-pcc-optional.md`.
   - App signing config (`Config/Local.xcconfig`): needed before app phase A1.
   - Price-provider key: needed before Phase 8.

## Phase 0 complete when
- [ ] `scripts/check-setup.sh` passes with no required failures
- [ ] Optional items recorded as done, started, or deferred

## Done
Report the final check table and the optional-item statuses, then 'Phase 0 complete.'

## Commit
Follow the commit-plan skill: propose any commits (for example the ADR 0007 table) and the
`phase-0-done` tag for the maintainer. If nothing changed, propose only the tag. Do not stage,
commit, push, or tag.
