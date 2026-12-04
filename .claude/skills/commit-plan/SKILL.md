---
name: commit-plan
description: Propose how to commit the current working-tree changes — logical groupings, exact git add paths, commit messages, and the phase tag when a phase is complete — for the maintainer to run. Use at the end of a phase or whenever the maintainer asks what to commit. Never runs git write commands.
allowed-tools: Bash(git status) Bash(git status *) Bash(git diff) Bash(git diff *) Bash(git log *) Bash(git show *) Read Glob Grep
---

# Commit plan

The maintainer makes every commit and push. Your job is to propose them, clearly enough that the
maintainer can review and paste.

## Never

- Never run `git add`, `git commit`, `git push`, `git reset`, `git restore`, `git stash`, or any
  other command that changes the index, history, or remote. (A hook blocks them anyway.)
- Never add AI attribution trailers (e.g. `Co-Authored-By`) to proposed messages.

## Steps

1. Read the state: `git status --short`, `git diff --stat`, `git diff` (and `git diff --cached` if
   anything is already staged), and `git log --oneline -10` to match the existing message style.
2. Flag anything that should **not** be committed, and leave it out of every group:
   - `.env` or any file containing key-shaped values; Keychain exports; `*.p8`, `*.p12`
   - Build output (`.build/`, `DerivedData/`), `*.sqlite`, anything under `Bench/Results/local/`
   - Files under `Bench/Results/` other than `report.md`, `metrics.json`, `traces/*.json`
   - Anything under `Bench/Cassettes/prices/` or `Bench/Datasets/heldout/`
   - Anything copied from `~/Library/Application Support/Receipts/`
3. Group the remaining changes into the fewest commits that each make sense on their own, in
   this order of preference: spec/docs changes, schema changes, code with its tests, tooling.
   Code and the tests for it go in the same commit.
4. For each commit, write:
   - Subject: imperative mood, ≤ 72 characters, no trailing period.
   - Body (one or two `-m` paragraphs): what changed and why, referencing spec sections or phase
     numbers where useful.
5. Output one fenced shell block the maintainer can run as-is, with explicit paths (never
   `git add -A` or `git add .`):

```
git add <paths>
git commit -m "<subject>" -m "<body>"
```

   **End of a phase:** if you were invoked because a phase skill's checklist fully passed, add an
   annotated tag after the last commit, named for the phase skill's suffix (`phase-0-done`,
   `phase-1-done`, …):

```
git tag -a phase-N-done -m "Phase N complete: <phase title>"
```

   Never propose a phase tag when any checklist item failed or was skipped.

   End the block with `git status --short` so the maintainer can confirm a clean tree.
6. After the block, list anything you left out and why. If a pushed change should be checked
   afterwards (for example, CI), say so in one line. Do not suggest `git push` unless asked;
   the maintainer decides when to push. If you proposed a tag, note in one line that tags are
   pushed separately (`git push origin phase-N-done`).
