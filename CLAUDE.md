# Receipts — Claude Code Workspace

Receipts is a local-first research agent for US stocks: it answers questions from SEC filings and
price data, and every claim carries a receipt pointing at its evidence. Swift package
(`ReceiptsKit`), CLI (`receipts`), local service (`receiptsd`), testbench (`ReceiptsBench`), and a
Mac + iOS app.

You are the coding agent. The maintainer runs the phase skills (`/receipts-phase0`,
`/receipts-phase1`, …). You implement the phase, run its test checklist, report results, and then
propose commits with `/commit-plan`. **The maintainer makes every commit and push.**

## Workspace map

- `docs/agent-spec.md` — authoritative spec for the agent, service, and build phases
- `docs/app-spec.md` — Mac + iOS app
- `docs/testbench-spec.md` — datasets, metrics, experiments, release gates
- `docs/decisions/` — architecture decision records; add one for any significant design change
- `docs/development-setup.md` — building from source; where personal settings live
- `schemas/` — JSON Schemas; **normative**
- `Sources/ReceiptsCore|ReceiptsData|ReceiptsModels` — library
- `Sources/receipts`, `Sources/receiptsd` — executables
- `Bench/` — testbench target, datasets, cassettes, results
- `Apps/Receipts/` — Xcode app project (created in app phase A1)
- `Tests/` — unit tests (Swift Testing)
- `Config/` — xcconfig files and entitlements for Xcode targets; `Local.xcconfig` is personal and git-ignored
- `.claude/skills/` — phase skills (`receipts-phaseN`) and `commit-plan`
- `.claude/templates/phase-skill.md` — template for new phase skills (not a skill itself)
- `.claude/hooks/block_git_writes.py` — blocks git and gh commands that change repository state
- `scripts/tests/test_hooks.sh` — tests for the git-write hook and pre-commit checks; run it after
  changing any hook
- `scripts/check-setup.sh` — machine setup check (any machine, any time); `/receipts-setup` wraps
  it. Setup is not a phase and never gets a tag

## Hard rules

1. **Respect the non-goals** (agent-spec.md §2.3). Never add advice, price targets, sizing,
   brokerage/order/portfolio features, market-wide screening, or alerts. If a request implies
   one, stop and ask.
2. **Keep the agent general-purpose.** Every capability, endpoint, field, and default must make
   sense to any outside user. Never add caller-specific behavior.
3. **Schemas first.** To change a data contract, change the JSON Schema in `schemas/` first, then
   the Swift type, then the round-trip test. Breaking changes bump the schema major version.
4. **No unsourced numbers.** Numbers and dates in model output must come from tool evidence and
   pass the checker (agent-spec.md §8). Never weaken the checker to make a test pass, and never
   raise supported-claim rate at the expense of completeness without reporting both.
5. **Point-in-time lives in the data layer.** Never add a code path that lets a pipeline fetch
   data unfiltered by `asOf`. Pipelines hold an `AsOfScope`; filings are reached only through
   handles from the scoped filing list.
6. **Coverage is always honest.** Never report `complete` coverage when any source or item was
   missed. An empty result without coverage is a bug.
7. **No network in tests.** Unit tests use fixtures; the bench uses cassettes in replay mode.
8. **No secrets in the repo.** Provider keys live in Keychain. Never write a key to a file, log,
   fixture, or cassette.
9. **Never commit third-party price data.** Price-provider responses may not be redistributable.
   Price cassettes are local-only (see `Bench/Cassettes/README.md`). SEC EDGAR data is fine.
10. **Verify Apple API names against the installed SDK.** Spec code marked *illustrative* is
   intent, not API truth. Report mismatches rather than guessing.
11. **No personal signing data in committed files.** Team IDs, bundle ID prefixes, and the PCC
    opt-in live only in `Config/Local.xcconfig` (git-ignored). Never write them into
    `project.pbxproj`, a committed xcconfig, or a shared scheme; never edit `Local.xcconfig`
    unless the maintainer asks. See `docs/development-setup.md`.
12. **Runtime data never enters the repo.** Never read the held-out set or anything under
    `~/Library/Application Support/Receipts/`, and never copy traces, caches, or service requests
    into `Bench/` or any fixture (agent-spec.md §13.1).
13. **Phases in order.** Do not start phase N+1 until phase N's checklist passes. Report each
    item pass/fail. Never start a phase on your own; phase skills run only when the maintainer
    invokes them. A phase's skill must be committed before that phase runs: at the end of each
    phase, draft or review the next phase's skill (template step "Next phase skill") so it is
    committed with this phase's work. Completed phases are tagged `phase-N-done` by the
    maintainer; `/commit-plan` proposes the tag command.
14. **Never stage, commit, push, or rewrite history.** No `git add`, `commit`, `push`, `reset`,
    `restore`, `stash`, `checkout`, `rebase`, `merge`, `tag`, and no `gh` commands that create
    or change PRs, repos, or releases. Read-only git (`status`, `diff`, `log`, `show`) is fine.
    When work is ready, use `/commit-plan` to propose commits and messages; the maintainer runs
    them.

## If something is ambiguous

Check the specs first. If still unclear, ask the maintainer ONE specific question. Never make a
consequential assumption silently.
