---
name: receipts-phase2
description: Phase 2 — EDGAR data layer (ReceiptsData) with point-in-time scope, cache, cassettes, and coverage
disable-model-invocation: true
---

# Phase 2: EDGAR data layer

Builds `ReceiptsData`: everything that fetches, caches, parses, and time-filters SEC EDGAR data.
No models, no pipelines, no price data (v0.2). This phase makes "point-in-time by construction"
true in code: nothing above this layer can see data published after `asOf`.

Reference: docs/agent-spec.md §2.4 (principles 6–7), §4.1–4.5 (data layer), §5.2 (Evidence),
§5.9 (Coverage), §13.1 (data classes); docs/decisions/0004, 0006, 0007.

## Pre-flight
- Phase 1 checklist passed and tagged `phase-1-done`.
- Read the referenced sections in full, and docs/decisions/0008 (encoding and validation).
- Use the Phase 1 types in `Sources/ReceiptsCore/Schemas/` (`Evidence`, `EvidenceKind`,
  `SourceRef`, `TypedValue`, `Interval`, `Coverage`, `CoverageStatus`, `SourceCheck`,
  `CoverageGap`, `GapReason`) rather than redefining them; if a Phase 1 type does not fit, stop
  and propose a schema change (schemas first, CLAUDE.md rule 3). Time ranges are `Interval`
  (`{start, end}`), not `DateInterval`. Encode and decode schema types only with
  `ReceiptsJSON.encoder()` / `.decoder()` (millisecond UTC dates, Decimal as JSON number).
- The SEC contact is saved in `~/Library/Application Support/Receipts/config.json` (Phase 0;
  needed only for recording).
- No third-party dependency is added in this phase without an ADR. Prefer Foundation and the
  system `SQLite3` module.

## Design constraints (non-negotiable)
1. **`AsOfScope` is the only door.** Every public data accessor takes an `AsOfScope`. There is no
   API that returns unfiltered data.
2. **`FilingRef` has no public initializer.** It can only be obtained from
   `filings(cik:in:)`, so a document can only be fetched for a filing that passed the scope's
   filter. `document(_:part:)` also re-checks `ref.acceptanceDateTime <= scope.asOf` and throws
   a data-layer error if not (defense in depth; the bench treats this as a bug).
3. **Coverage is recorded as data is fetched**, not reconstructed afterwards. Every expected item
   that is not retrieved or not parsed becomes a `CoverageGap` with a `GapReason`.
4. **No network in tests.** Unit tests read committed fixtures. Recording is a separate,
   explicit command run by the maintainer.
5. **Runtime cache lives outside the repo** (`~/Library/Application Support/Receipts/cache/` by
   default; tests use a temporary directory). Refuse a cache path inside a git working tree.

## Steps

1. **Core types** in `Sources/ReceiptsData/Model/`:
   `CIK` (zero-padded 10 digits), `Ticker`, `AsOfScope` (`asOf: Date`, UTC), `FilingRef`
   (accession, form, filingDate, acceptanceDateTime, items, primaryDocument, CIK; internal init),
   `DocumentPart` (.primary, .exhibit(String)), `Document`, `Section` (stable ID, item, title,
   paragraphs with IDs, `splitConfidence`), `ReportedFact` (concept, unit, value as `Decimal`,
   period as `Interval` (an instant has `start == end`), accession, filed date, form, fiscal
   year/period).
2. **EDGAR HTTP client** (`EDGARClient`):
   - `User-Agent` from a `SECUserAgentProvider`, resolved in this order (first non-empty wins):
     1. explicit value passed by the caller (the CLI's `--sec-user-agent` flag);
     2. environment variable `RECEIPTS_SEC_USER_AGENT` (scripts, CI);
     3. `secUserAgent` in `~/Library/Application Support/Receipts/config.json`;
     4. otherwise throw a typed error whose message gives the `receipts config set` command.
     Validate the form `<name>/<version> <email>` loosely (non-empty name, one `@`). Never fall
     back to a placeholder. The app supplies its own value at step 1 (app-spec §3.1).
   - Token-bucket limiter, default 8 requests/s (configurable, hard cap 10).
   - Retry with exponential backoff on 429 and 5xx (max 3); honor `Retry-After`.
   - Every request goes through the `CoverageRecorder` for the active request.
3. **Response store** with three modes, chosen at construction:
   - `.live` — network, write-through SQLite cache keyed by URL, with fetch time.
   - `.record(cassette:)` — network, and save each response into a cassette file.
   - `.replay(cassette:)` — cassette only; a miss throws (never a network call).
   Cassettes are JSON, one file per case group, under `Tests/Fixtures/edgar/` (unit tests) or
   `Bench/Cassettes/edgar/` (bench). Store response bodies verbatim, plus URL and status.
4. **Submissions** (`data.sec.gov/submissions/CIK##########.json`): parse recent filings and
   follow the `files` array for older filing pages. Produce `FilingRef`s with 8-K item codes.
   `filings(cik:in:)` returns only filings with `acceptanceDateTime <= scope.asOf`.
5. **Ticker resolution** (`TickerResolver`): current map from `company_tickers.json`, cached
   daily. Resolve a ticker as of `scope.asOf`; if the resolver cannot confirm the mapping held at
   that date (no history available), return the result with a `limitation` flag rather than
   guessing. Support a small committed overrides file
   (`Sources/ReceiptsData/Resources/ticker-history.json`) for known ticker changes and reuse;
   start it empty with a documented format.
6. **XBRL company facts** (`data.sec.gov/api/xbrl/companyfacts/CIK##########.json`): parse into
   `ReportedFact`. `facts(cik:concepts:in:)` keeps a fact only if its `filed` date ≤ the scope date
   **and** its accession is among the scope's visible filings, which excludes later restatements.
7. **Documents and sections**:
   - Fetch primary documents and exhibits from EDGAR archives via `FilingRef` only.
   - HTML → text with a small internal converter (block elements become paragraph breaks, entities
     decoded, scripts/styles dropped). No dependency.
   - `SectionSplitter`: 10-Q/10-K Items (Part I 1, 1A, 2, 3, 4; Part II 1, 1A, 2, …), 8-K Items,
     and exhibits. Stable IDs `edgar:<accession>#<item>` and paragraph IDs `:p<n>`. Heuristic
     fallback when headings are irregular, with lower `splitConfidence`.
8. **Evidence adapters**: functions that turn `FilingRef`, `Section` paragraphs, and
   `ReportedFact`s into Phase 1 `Evidence` values: `kind` `.filingMetadata`, `.filingText`, or
   `.xbrlFact`; `source` a `SourceRef` with `provider: "edgar"`, the `accession`, and the
   document or API `url`; `publishedAt` the acceptance time or filed date; `excerpt` at most
   1,200 characters; `TypedValue`s (with `period` as `Interval`) populated for facts. Coverage
   source names match the schema examples: `edgar.submissions`, `edgar.filing`, `edgar.xbrl`.
   Tests validate adapter output against `evidence.schema.json` with the Phase 1 test validator
   (`RepoPaths`/`SchemaRegistry` in ReceiptsCoreTests; move them to a shared test-support target
   if ReceiptsDataTests needs them).
9. **Config command (CLI)**: `receipts config set sec-user-agent "<value>"` and
   `receipts config get sec-user-agent`. Writes and reads `config.json` (creating the folder if
   needed, file mode 0600), preserving any other keys. `get` prints the value, since the user
   asked for it.
10. **Recording command (maintainer-run, network)**: `swift run receipts dev record-fixtures
   --tickers <list> --as-of <date> --out Tests/Fixtures/edgar/<name>.json`. Hidden from normal
   help. Propose the fixture companies to the maintainer before recording, covering: one large
   cap with long history, one company with an XBRL restatement, one with a ticker change, and one
   small cap with many 8-Ks. Choose companies only for those coverage needs, and wait for the
   maintainer's approval of the list. Keep each cassette small (only the URLs the tests need).
11. **Tests** (Swift Testing, replay mode only), in `Tests/ReceiptsDataTests/`:
    - `AsOfScopeTests`: filings after `asOf` excluded; `FilingRef` cannot be constructed outside
      the module (compile-level: no public init); `document` throws for a ref outside scope.
    - `RestatementTests`: a fact restated after `asOf` is excluded; visible before restatement.
    - `SubmissionsPagingTests`: older filings from the `files` pages are included.
    - `SectionSplitterTests`: 10-Q, 10-K, and 8-K fixtures split into expected items with stable
      IDs; irregular headings fall back with lower confidence.
    - `CoverageTests`: a cassette with one missing response yields `partial` with that URL in
      `gaps`; a cassette missing the submissions file yields `unavailable`; a complete cassette
      yields `complete`.
    - `ReplayTests`: a replay miss throws and makes no network call.
    - `UserAgentTests`: resolution order (explicit > env > config file); missing everywhere
      produces the typed error; malformed values rejected; config file read from a temporary
      directory, never the real one.
    - `ConfigFileTests`: `set` creates the folder and file with mode 0600 and keeps other keys.
    - `CachePathTests`: a cache directory inside a git working tree is refused.
    - Keep the existing `EdgarLimitsTests` passing (rate limit ≤ 10).

## Test checklist
- [ ] `swift build` succeeds with no warnings in ReceiptsData
- [ ] `swift test` passes with networking disabled (no test reaches the network)
- [ ] All tests in step 11 exist and pass
- [ ] Fixture files are EDGAR-only, small, and contain no keys or personal data
- [ ] No public API in ReceiptsData returns filings, documents, or facts without an `AsOfScope`
- [ ] `FilingRef` has no public initializer: `grep -rn "public init" Sources/ReceiptsData/Model/FilingRef.swift`
      prints nothing
- [ ] Runtime cache path defaults to Application Support and refuses a git working tree
- [ ] `scripts/tests/test_hooks.sh` still passes
- [ ] If any file in `schemas/` changed: `uv run scripts/validate-schemas.py` passes

## Done
Report: 'Phase 2 complete. All tests passed.' or list failures. List any spec ambiguities found
and how they were resolved, so the maintainer can decide whether a spec edit or ADR is needed.

## Next phase skill
Before proposing commits, prepare the skill for the next phase (agent-spec.md §14):
- If `.claude/skills/receipts-phase3/SKILL.md` does not exist, draft it from
  `.claude/templates/phase-skill.md`, the §14 row, the referenced spec sections, and what this
  phase actually built (type names, file paths, decisions, anything deferred).
- If it exists, review it against what this phase built and propose specific edits.
Show the maintainer the draft or the edits for review. It is committed with this phase's work,
so every phase's instructions are in the repo before that phase runs.

## Commit
When the checklist passes, follow the commit-plan skill: propose commits, messages, and the
`phase-2-done` tag for the maintainer. Do not stage, commit, push, or tag.
