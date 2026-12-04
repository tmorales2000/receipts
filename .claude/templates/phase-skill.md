<!-- Template for .claude/skills/receipts-phaseN/SKILL.md. Not a skill itself. -->
---
name: receipts-phaseN
description: Phase N — one-line description shown in the / menu
disable-model-invocation: true
---

# Phase N: Title

Reference: docs/<spec>.md §<sections>

## Pre-flight
- Phase N-1 checklist passed.
- Read the referenced sections in full before writing code.

## Steps
1. [Exact step with file path]
2. [Exact step]

## Test checklist
- [ ] [Exact command and expected result]

## Done
Report: 'Phase N complete. All tests passed.' or list failures.

## Next phase skill
Before proposing commits, prepare the skill for the next phase (agent-spec.md §14):
- If `.claude/skills/receipts-phase<N+1>/SKILL.md` does not exist, draft it from
  `.claude/templates/phase-skill.md`, the §14 row, the referenced spec sections, and what this
  phase actually built (type names, file paths, decisions, anything deferred).
- If it exists, review it against what this phase built and propose specific edits.
Show the maintainer the draft or the edits for review. It is committed with this phase's work,
so every phase's instructions are in the repo before that phase runs.

## Commit
When the checklist passes, follow the commit-plan skill: propose commits, messages, and the
`phase-N-done` tag for the maintainer. Do not stage, commit, push, or tag.
