# Receipts — Research Agent Specification

**Version:** 0.3 (draft) · **Date:** December 2026 · **Owner:** Tony Morales
**Repository:** `receipts` (public) · **Status:** Not started

> **Working name.** "Receipts" is a placeholder. Rename freely; module and binary names in this
> document follow the project name (`ReceiptsKit`, `receipts`, `receiptsd`, `ReceiptsBench`).

Companion documents in this folder:

| Document | Covers |
|---|---|
| `agent-spec.md` (this file) | The agent: responsibility, schemas, tools, pipelines, models, checker, service API, build phases |
| `app-spec.md` | Mac + iOS SwiftUI app with voice input |
| `testbench-spec.md` | Swift testbench: datasets, metrics, experiments, release gates |

---

### Changes in 0.3

Private Cloud Compute needs Apple's managed entitlement on the developer team that signs the
build, during development as well as distribution, and it does not work in simulators. Receipts
must run fully without it.

| Area | Change | Sections |
|---|---|---|
| Default profile | New `local` profile (on-device + MLX) is the default for the CLI and the testbench. v0.1 works end to end with no entitlement. | 2.5, 6.2 |
| PCC | Optional provider, used only when available; missing entitlement, ineligible device, or simulator fall back per step and are recorded. | 6.1, 6.3 |
| PCC experiments | Run through a small signed host app; results published as reproducible only with the entitlement. | 6.5, 14 |
| Open question Q1 | Assume SwiftPM command-line tools (CLI, `receiptsd`, bench) cannot use PCC. | 6.1, 15 |

### Changes in 0.2

From an external design review. Details in each section.

| Area | Change | Sections |
|---|---|---|
| Release scope | Four releases. **v0.1 is EDGAR-only**: no price provider, no `receiptsd`, no app. | 2.5, 14 |
| Checker | Numeric claims carry structured assertions (concept, entity, period, unit, value) matched as a whole. Headline references a checked claim. "Guarantee" language replaced with "evaluated verification". | 2.1, 2.4, 5.3, 8 |
| Coverage | Every response carries a typed `coverage` block. An empty result is never ambiguous. | 5.9, 5.10, 10 |
| Material events | Public `disruption` severity removed. Receipts reports event type and filing facts; impact policy belongs to the caller. | 5.5, 5.6 |
| Temporal | Accession lookups resolve through the as-of-filtered filing set; unadjusted prices plus split table; CIK-keyed ticker history; exchange calendar; caller facts are the caller's responsibility. | 4.3 |
| Causation | *Explain a move* labels each explanation: documented, contributing, timing only, or none. | 5.3, 10.3 |
| Envelopes | Normative schemas for every request and response envelope. Every response with claims carries the cited evidence. | 5.7, 5.10 |
| Runtime data | Storage outside any repo; `retain: false` request option; `batch-local` can never use a network model; three data classes. | 6.2, 11, 12, 13 |

## 1. How to use this document

Written for three readers: a Claude Code agent executing build phases, the maintainer supervising
the build, and an outside reader evaluating the design.

**For Claude Code.** Work phases in order (§14). Each phase has a Claude Code skill
(`/receipts-phaseN`, invoked only by the maintainer) that points at the relevant sections. Schemas in §5 are normative: the JSON
Schema files in `schemas/` are the source of truth and Swift types are generated from or
validated against them. Code sketches marked *illustrative* show intent; verify Apple API names
against the installed SDK before relying on them. If something is ambiguous, ask one specific
question; never make a consequential assumption silently.

**Conventions.** MUST / MUST NOT / SHOULD carry their RFC 2119 meanings. `> ⚠` marks risks.
`> ❓` marks open questions that need a decision before or during the named phase.

---

## 2. What the agent is

### 2.1 Responsibility (one sentence)

**Answer research questions about one US-listed company's stock, as of a given point in time,
using public SEC filings and price data, and return a typed brief in which every claim carries a
receipt pointing at the evidence behind it, checked by a verification step whose accuracy is
measured.**

The checker reduces unsupported claims; it does not make them impossible. Its error rates are
reported by the testbench (`testbench-spec.md` §5) and stated in the README.

### 2.2 What it does

| Capability | Example question |
|---|---|
| **Overview** | "What's NVDA been doing, and what's coming up?" |
| **Explain a move** | "Why did PTON drop 12% on Oct 3?" |
| **Upcoming events** | "Anything scheduled for AAPL in the next 30 days?" |
| **Filing question** | "Does the latest 10-Q mention going-concern doubt?" |
| **What changed** | "What's new in their risk factors since last quarter?" |
| **Catalyst list** (programmatic) | Typed list of dated events for a ticker and horizon |
| **Material events scan** (programmatic) | Typed list of recent material filing events (offerings, M&A, delisting notices, reverse splits, going-concern doubt, …) with stated facts |
| **Narrate facts** (programmatic) | Plain-language explanation of caller-supplied metrics, grounded in those facts plus filings |

Every capability accepts an **`asOf`** timestamp. The agent behaves as if it were that moment:
no data published after `asOf` may influence the answer (§4.3).

### 2.3 What it does not do (non-goals)

These are design constraints, not omissions. Each is enforced in code and covered by the
testbench.

- **No advice.** No buy/sell/hold, price targets, entry or exit levels, position sizing, portfolio
  allocation, or predictions of future price. Requests for these are refused (§9).
- **No brokerage, orders, accounts, or portfolios.** The agent has no tool that can touch money.
- **No market-wide screening or ranking.** One ticker per request. No "find me stocks that…".
- **No scheduling, alerts, or notifications.** It runs when called and returns.
- **No unsourced numbers.** The model never produces a figure that did not come from a tool (§8).
- **No whole-document stuffing.** No step sends an entire filing to a model (§7).
- **No private data.** Inputs are a ticker, a question, a date, and (for Narrate) caller-supplied
  facts. Nothing else about the caller is collected or stored.

### 2.4 Design principles

1. **Tools compute, models reason.** Arithmetic, statistics, dates, and data retrieval are
   deterministic Swift code. Models classify, select, and write.
2. **Bounded agency.** Four of five interactive capabilities run fixed pipelines with model calls
   at specific steps. Only *Filing question* runs a tool-choosing loop, with a hard cap on calls
   and tokens. Bounded pipelines are more reliable, cheaper on quota, and measurable.
3. **Cheapest evidence first.** Metadata → structured data (XBRL) → targeted sections → retrieval
   over text. Never the whole document.
4. **Design to the context window, not around it.** Every step has a token budget sized for the
   model that runs it (§7). Fitting the budget is a requirement, not an optimization.
5. **Receipts or it didn't happen.** A claim the checker cannot verify against its cited evidence
   is removed before the caller sees it, and the removal is reported. Verification is evaluated,
   not assumed.
6. **Say what was covered.** Every response states which sources were checked and whether
   coverage was complete. "No events found" and "could not check" are different answers.
7. **Point-in-time by construction.** `asOf` filtering happens in the data layer, below the model,
   so the model cannot see the future even by mistake.
8. **Local-first, model-agnostic.** Default to models that run on the device: Apple's on-device
   Foundation Model plus a local MLX model. Private Cloud Compute is an optional upgrade where the
   build carries Apple's entitlement. Any `LanguageModel`-conforming provider can be swapped in,
   including a Core AI model. The testbench compares them on the same evals.

### 2.5 Release scope

| Release | Contents | Data sources |
|---|---|---|
| **v0.1** | ReceiptsKit; capabilities: *Filing question*, *What changed*, *Upcoming events*, *Catalyst list*, *Material events scan*; claim checker; refusals; `receipts` CLI; testbench v1 | SEC EDGAR only |
| **v0.2** | Price data; *Overview*, *Explain a move*, *Narrate*; `receiptsd` (HTTP/SSE + MCP); model comparison results | EDGAR + price provider |
| **v0.3** | Mac + iOS app with voice (`app-spec.md`) | same |
| **v0.4** | Core AI provider, additional providers, expanded evaluation | same |

v0.1 needs no price provider, no API keys, and no Private Cloud Compute entitlement, so anyone with
a supported Mac can clone it, run it, and reproduce the published benchmark (`local` profile). It
also keeps third-party data licensing out of the first release.

---

## 3. System shape

```
┌────────────────────────── ReceiptsKit (Swift package) ───────────────────────────┐
│                                                                                  │
│  ReceiptsCore      schemas · orchestrator · pipelines · checker · refusal · trace │
│  ReceiptsData      EDGAR · XBRL · section splitter · price providers · cache     │
│  ReceiptsModels    model routing · profiles · budgets · providers               │
│                                                                                  │
└───────────────┬───────────────────────────┬───────────────────────┬──────────────┘
                │ in-process                │ in-process            │ in-process
        ┌───────┴────────┐        ┌─────────┴─────────┐    ┌────────┴────────┐
        │ Receipts app   │        │ receiptsd (macOS) │    │ receipts (CLI)  │
        │ Mac + iOS      │        │ HTTP/SSE + MCP    │    │ dev + scripting │
        └────────────────┘        └─────────┬─────────┘    └─────────────────┘
                                            │ localhost HTTP / MCP stdio
                                   any external client
                          (scripts, Claude Desktop, other services)
```

- **One implementation.** All three front ends link the same package. There is no second agent.
- **`receiptsd`** is the integration surface for non-Swift clients (§11).
- **`ReceiptsBench`** (see `testbench-spec.md`) links the same package and drives it with recorded
  data.

### 3.1 Platforms and toolchain

| Item | Requirement |
|---|---|
| OS | macOS 27+, iOS 27+ (Private Cloud Compute model availability) |
| Hardware | Apple Silicon; Apple Intelligence–capable device for Foundation Models |
| Language | Swift 6, strict concurrency |
| Tests | Swift Testing |
| HTTP server (`receiptsd`) | Hummingbird 2 (lightweight, async) |
| MCP | Official Swift MCP SDK |
| Local model provider | MLX Swift (`mlx-swift-lm`); Core AI provider later (§6.4) |
| Storage | SQLite (cache, traces); SwiftData in the app for history only |

### 3.2 Repository layout

```
receipts/
├── Package.swift
├── CLAUDE.md
├── .claude/
│   ├── settings.json
│   ├── skills/                  # receipts-phase0 … receipts-phase11, commit-plan (each a SKILL.md)
│   ├── templates/phase-skill.md # template for phase skills
│   └── hooks/block_git_writes.py
├── schemas/                      # JSON Schema — normative
│   ├── query.schema.json
│   ├── brief.schema.json
│   ├── evidence.schema.json
│   ├── catalyst-event.schema.json
│   ├── material-event.schema.json
│   ├── narrate.schema.json
│   └── trace.schema.json
├── Sources/
│   ├── ReceiptsCore/
│   ├── ReceiptsData/
│   ├── ReceiptsModels/
│   ├── receipts/                 # CLI executable
│   └── receiptsd/                # service executable
├── Tests/                        # unit tests (Swift Testing), fixtures
├── Apps/Receipts/                # Xcode multiplatform app (see app-spec.md)
├── Bench/                        # testbench: Sources/ReceiptsBench, PCCHost (signed app, §6.5), Datasets, Cassettes, Profiles, Results
├── Config/                       # xcconfig files + entitlements; Local.xcconfig is personal and git-ignored
├── scripts/                      # install-hooks.sh, hooks/pre-commit
├── .github/workflows/ci.yml
└── docs/
    └── decisions/                # architecture decision records
```

---

## 4. Data layer (`ReceiptsData`)

### 4.1 Sources

| Source | Used for | Key needed | Release | Notes |
|---|---|---|---|---|
| SEC EDGAR submissions (`data.sec.gov/submissions/CIK##########.json`) | Filing list: form type, filing date, acceptance time, 8-K item codes, accession numbers, primary document | No | v0.1 | Requires descriptive `User-Agent` with contact email (resolution order in development-setup §2); ≤10 requests/s |
| EDGAR archives | Filing documents and exhibits (e.g., 8-K Ex. 99.1) | No | v0.1 | Same rules |
| EDGAR XBRL company facts (`data.sec.gov/api/xbrl/companyfacts/…`) | Reported financial figures with concept, period, unit, and filing reference | No | v0.1 | Facts carry `filed` date and accession; used for as-of filtering |
| EDGAR ticker↔CIK map | Ticker resolution | No | v0.1 | Cached daily; history kept (§4.3) |
| Price provider (pluggable) | **Unadjusted** daily OHLCV bars and corporate actions (splits) | Depends on provider | v0.2 | v0.2 ships one provider (user's own key) and a fixture provider for tests |

> ⚠ **News is out of scope.** Explanations rely on filings and press-release exhibits. This is
> stated plainly in the README and in every brief's limitations. A `NewsProvider` protocol is
> reserved for later.

> ❓ **Price data for v0.2.** Choose the provider and confirm its limits and redistribution terms
> before Phase 8.

### 4.2 Interfaces

*Illustrative.*

```swift
/// The only handle pipelines hold. Created once per request from `asOf`; every accessor takes it.
public struct AsOfScope: Sendable { public let asOf: Date }

public protocol FilingSource: Sendable {
    func filings(cik: CIK, in scope: AsOfScope) async throws -> [FilingRef]   // metadata only, filtered
    func document(_ ref: FilingRef, part: DocumentPart) async throws -> Document
    // FilingRef has no public initializer: it can only come from filings(cik:in:), so a
    // pipeline cannot fetch a document outside its scope.
}
public protocol FactsSource: Sendable {
    func facts(cik: CIK, concepts: [XBRLConcept], in scope: AsOfScope) async throws -> [ReportedFact]
}
public protocol PriceProvider: Sendable {                                    // v0.2
    func dailyBars(cik: CIK, from: Date, to: Date, in scope: AsOfScope) async throws -> [Bar]   // unadjusted
    func splits(cik: CIK, in scope: AsOfScope) async throws -> [Split]
}
public protocol CoverageRecorder: Sendable {
    func checked(_ source: String, expected: Int?, retrieved: Int)
    func gap(_ source: String, reason: GapReason, detail: String?)
}
public protocol SectionSplitter: Sendable {
    func sections(of doc: Document) throws -> [Section]   // 10-Q/10-K Items, 8-K Items, exhibits
}
```

### 4.3 Point-in-time rules (`asOf`)

`asOf` is an absolute timestamp (UTC). Default: now.

| Data | Visible when |
|---|---|
| Filing | `acceptanceDateTime ≤ asOf` |
| Filing section or exhibit requested by accession | Only if that accession is in the request's as-of-filtered filing set. Tools take a `FilingRef` obtained from that set, never a raw accession string. |
| XBRL fact | Its `filed` date ≤ `asOf` date **and** its accession is visible |
| Daily bar for date D (v0.2) | D's actual session close ≤ `asOf`. Session times come from an exchange calendar that includes early closes and holidays. |
| Price level (v0.2) | Bars are stored **unadjusted**. Split adjustment, when needed for a statistic, uses only splits effective ≤ `asOf`. |
| Ticker ↔ company | Resolved through CIK-keyed ticker history: a ticker means the company that held it at `asOf`. Ticker reuse and changes are handled; when history is missing, the brief carries a limitation. |
| Caller-supplied facts (`Narrate`) | Not checkable against `asOf`. The caller is responsible for their point-in-time correctness; documented in the API. |

These filters MUST be applied inside the data layer, before anything reaches a tool result. No
API exists to fetch unfiltered data from inside a pipeline, and the type system enforces it:
pipeline code only ever holds an `AsOfScope`, and every data accessor requires one.

> ⚠ Restated financials: XBRL company facts include later restatements of earlier periods. The
> `filed`/accession filter excludes them when `asOf` precedes the restating filing. Tests cover this.

### 4.4 Caching and replay

- All HTTP responses are cached in SQLite keyed by URL + provider, with fetch time.
- **Record/replay ("cassettes")**: in replay mode, the data layer serves only from a cassette
  file and fails on any cache miss. The testbench always runs in replay mode, so evals are
  reproducible and never hit EDGAR.
- EDGAR rate limiting is enforced client-side with a token bucket (≤10 req/s, configurable lower).

### 4.5 Section splitting

Deterministic, no model:

- **10-Q / 10-K**: split on standard Item headings (Part I Item 1, 1A, 2, 3, 4; Part II Item 1,
  1A, …). Fall back to heading heuristics; record `splitConfidence`.
- **8-K**: split on Item numbers; attach exhibits separately (99.1 press release is the most
  common evidence source for earnings moves).
- Every section gets a stable ID: `edgar:<accession>#<item>` (e.g.,
  `edgar:0001018724-24-000123#item2.02`). Paragraph-level IDs append `:p<n>`.

---

## 5. Schemas (`schemas/`, mirrored in `ReceiptsCore`)

JSON Schema files are normative. Swift types MUST round-trip through them (CI test). Every
top-level response carries `schemaVersion` (semver). Breaking changes bump the major version.

*Swift shown for readability; fields are the contract.*

### 5.1 Query

```swift
public struct Query: Codable, Sendable {
    public var ticker: String                 // resolved, uppercase
    public var intent: Intent
    public var asOf: Date
    public var question: String?              // required for .filingQuestion
    public var date: DateInterval?            // .explainMove
    public var horizonDays: Int?              // .upcoming (default 30)
    public var form: String?                  // .whatsChanged (default latest 10-Q/10-K)
    public var section: String?               // .whatsChanged (default "1A")
}
public enum Intent: String, Codable, Sendable {
    case overview, explainMove, upcoming, filingQuestion, whatsChanged
}
```

### 5.2 Evidence

```swift
public struct Evidence: Codable, Sendable, Identifiable {
    public var id: String                     // stable, e.g. "edgar:…#item2.02:p3", "bars:NVDA:2025-10-03"
    public var kind: EvidenceKind             // .filingMetadata, .filingText, .xbrlFact, .priceBars,
                                              // .computedStat, .callerFact
    public var source: SourceRef              // URL / accession / provider + parameters
    public var publishedAt: Date?             // acceptance time, fact filed date, bar close
    public var excerpt: String?               // text evidence: the exact span, ≤ 1,200 chars
    public var values: [TypedValue]           // machine-readable numbers/dates in this evidence
}
public struct TypedValue: Codable, Sendable {
    public var name: String                   // "Revenues", "close", "pct_change_1d", "event_date"
    public var value: Decimal?                // numeric values
    public var date: Date?                    // date values
    public var unit: String?                  // "USD", "shares", "pct", "USD/share"
    public var period: DateInterval?          // for financial facts
}
```

### 5.3 Brief

```swift
public struct Brief: Codable, Sendable {
    public var schemaVersion: String
    public var query: Query
    public var status: BriefStatus            // .answered, .partial, .insufficientEvidence, .refused, .failed
    public var headlineClaimID: String?       // ID of a surviving claim; nil only if no claim survived
    public var claims: [Claim]                // only claims that passed the checker
    public var dropped: [DroppedClaim]        // claims removed by the checker, with reason
    public var evidence: [Evidence]           // everything cited by surviving claims
    public var explanation: ExplanationKind?  // set for .explainMove (§10.3)
    public var coverage: Coverage             // §5.9
    public var limitations: [String]          // e.g. "filings-based; no news coverage"
    public var refusal: Refusal?              // set when status == .refused
    public var traceID: String?               // nil when the request set retain: false
}
public struct Claim: Codable, Sendable {
    public var id: String
    public var text: String
    public var kind: ClaimKind                // .numeric, .date, .event, .qualitative
    public var assertions: [Assertion]        // required for .numeric and .date; see below
    public var evidenceIDs: [String]          // ≥ 1, all present in `evidence`
    public var check: CheckResult             // which checks ran and their outcomes (§8)
}
/// A structured statement of one value the claim makes. The checker matches the whole set of
/// fields, not just the value.
public struct Assertion: Codable, Sendable {
    public var concept: String                // XBRL concept (e.g. "us-gaap:Revenues") or tool value name
    public var entity: String                 // CIK
    public var period: DateInterval?          // reporting period or instant
    public var unit: String                   // "USD", "shares", "pct", "date"
    public var value: Decimal?
    public var date: Date?
    public var evidenceID: String
}
public enum ExplanationKind: String, Codable, Sendable {
    case documented                           // a filing explicitly attributes the move or reports the triggering event
    case contributingEvent                    // a material event in the window plausibly contributed; not attributed by the source
    case timingOnly                           // filings exist in the window but none speaks to the move
    case none                                 // no filing-based explanation found
}
```

### 5.4 CatalystEvent

```swift
public struct CatalystEvent: Codable, Sendable {
    public var ticker: String
    public var type: EventType                // see §5.6
    public var date: Date?                    // nil only if dateWindow is set
    public var dateWindow: DateInterval?      // for estimated events
    public var estimated: Bool                // true when inferred (e.g., earnings cadence)
    public var confidence: Double             // 0–1; 1.0 only for dates stated in a filing
    public var summary: String                // one sentence, checked
    public var evidenceIDs: [String]
}
```

### 5.5 MaterialEvent

```swift
public struct MaterialEvent: Codable, Sendable {
    public var ticker: String
    public var type: EventType                // §5.6
    public var occurredAt: Date               // acceptance time of the source filing
    public var form: String                   // "8-K", "424B5", ...
    public var items: [String]                // 8-K item codes, if any
    public var facts: [TypedValue]            // stated facts when present (e.g. offering amount, split ratio)
    public var summary: String                // one sentence, checked
    public var evidenceIDs: [String]
}
```

Receipts does not rate how much an event matters. Severity and impact depend on the reader's
purpose (and, for many events, on facts like deal size relative to the company), so callers apply
their own policy to `type` and `facts`.

### 5.6 EventType: deterministic mapping

Event types come from filing metadata wherever possible, with no model involved. This is a
**classification of what kind of filing event occurred**, not a prediction of price impact.

| Source signal | `EventType` |
|---|---|
| 8-K Item 2.02 | `earningsRelease` |
| 8-K Item 1.01 / 1.02 | `materialAgreement` / `agreementTermination` |
| 8-K Item 1.03 | `bankruptcy` |
| 8-K Item 2.01 | `acquisitionOrDisposition` |
| 8-K Item 3.01 | `delistingNotice` |
| 8-K Item 3.02 | `unregisteredSale` |
| 8-K Item 3.03 / 5.03 (split language detected) | `reverseSplit` |
| 8-K Item 4.01 / 4.02 | `auditorChange` / `nonReliance` |
| 8-K Item 5.01 | `changeOfControl` |
| 8-K Item 5.02 | `officerChange` |
| 8-K Item 5.07 | `shareholderVoteResult` |
| 8-K Item 7.01 / 8.01 | `regFD` / `otherEvent` |
| S-1, S-3, F-1, F-3 | `offeringRegistration` |
| 424B1–424B5 | `offeringPricing` |
| SC TO-T, SC TO-I, SC 14D9 | `tenderOffer` |
| DEFM14A, PREM14A | `mergerVote` |
| DEF 14A | `annualMeeting` |
| SC 13D (new) | `activistStake` |
| NT 10-Q, NT 10-K | `lateFiling` |
| 10-Q/10-K text: "substantial doubt … going concern" | `goingConcern` |
| Earnings cadence inference | `expectedEarnings` (estimated) |

The model writes the one-sentence `summary` and may extract `facts` from the cited section; both
pass the checker. It never assigns or changes `type`.

### 5.7 Narrate

```swift
public struct NarrateRequest: Codable, Sendable {
    public var ticker: String
    public var asOf: Date
    public var facts: [CallerFact]            // name, value, unit, description
    public var style: NarrateStyle            // .oneSentence, .short (≤ 3 sentences)
    public var includeFilings: Bool           // also pull recent material events as context
    public var retain: Bool                   // default true; false keeps request and facts out of traces (§12)
}
public struct NarrateResponse: Codable, Sendable {
    public var schemaVersion: String
    public var text: String
    public var claims: [Claim]                // each cites callerFact:<name> or filing evidence
    public var dropped: [DroppedClaim]
    public var evidence: [Evidence]           // every cited item, including caller facts as Evidence
    public var coverage: Coverage
    public var traceID: String?
}
```

Caller facts become `Evidence(kind: .callerFact)`. The agent explains them only within their
supplied `description`, never infers why they hold, and applies the advice rules (§9) to its own
output: a narration MUST NOT read as a recommendation. Caller facts are not checked against
`asOf` (§4.3).

### 5.8 Trace

```swift
public struct Trace: Codable, Sendable {
    public var id: String
    public var query: Query
    public var profile: String                // model profile used (§6.2)
    public var steps: [TraceStep]
    public var totals: Totals                 // tokens in/out, model calls, PCC requests, tool calls, latency
    public var quota: QuotaSnapshot?          // PCC quota status when available
    public var provenance: Provenance         // model IDs/versions, OS build, prompt template hashes,
                                              // inference settings, data response hashes
    public var coverage: Coverage
    public var outcome: BriefStatus
}
public struct TraceStep: Codable, Sendable {
    public var name: String                   // "parse", "gather.filings", "select", "synthesize", "check"
    public var model: String?                 // provider + model id, nil for tool-only steps
    public var budgetTokens: Int?
    public var inputTokens: Int?
    public var outputTokens: Int?
    public var toolCalls: [ToolCallRecord]
    public var evidenceAdded: [String]
    public var startedAt: Date
    public var durationMs: Int
    public var error: String?
}
```

> ❓ **Token counts.** Confirm what token-usage information each provider exposes. Where a
> provider does not report usage, count with the model's tokenizer where available, and otherwise
> estimate, flagging `estimated: true` in the step.

### 5.9 Coverage

```swift
public struct Coverage: Codable, Sendable {
    public var status: CoverageStatus         // .complete, .partial, .unavailable
    public var window: DateInterval?          // the period the request asked about
    public var sourcesChecked: [SourceCheck]  // e.g. submissions list, N filings fetched, XBRL facts
    public var gaps: [CoverageGap]            // what could not be checked, and why
}
public struct SourceCheck: Codable, Sendable {
    public var source: String                 // "edgar.submissions", "edgar.filing", "edgar.xbrl", "prices"
    public var itemsExpected: Int?
    public var itemsRetrieved: Int
}
public struct CoverageGap: Codable, Sendable {
    public var source: String
    public var reason: GapReason              // .upstreamUnavailable, .fetchFailed, .budgetExhausted,
                                              // .parseFailed, .notSupported
    public var detail: String?                // e.g. accession that failed
}
```

Rules:

- `complete`: every source the capability depends on was reached and every relevant item in the
  window was retrieved and processed.
- `partial`: some items were not retrieved or processed (any gap). Results are still returned.
- `unavailable`: a required source could not be reached at all. Lists are empty and MUST NOT be
  read as "nothing found".
- An empty event or catalyst list with `complete` means: no such events in the covered sources and
  window. It does not mean none exist anywhere (no news coverage).

### 5.10 Request and response envelopes

Every endpoint and library entry point has a normative request and response schema in `schemas/`.
Every response that contains claims also contains the full `evidence` those claims cite, and a
`coverage` block.

| Capability | Request | Response |
|---|---|---|
| Interactive capabilities | `Query` + `profile` + `retain` | `Brief` |
| Catalyst list | `CatalystsRequest { ticker, asOf, horizonDays, profile, retain }` | `CatalystsResponse { schemaVersion, events: [CatalystEvent], evidence, coverage, traceID? }` |
| Material events scan | `EventsRequest { ticker, asOf, lookbackDays, profile, retain }` | `EventsResponse { schemaVersion, events: [MaterialEvent], evidence, coverage, traceID? }` |
| Narrate (v0.2) | `NarrateRequest` | `NarrateResponse` |

---

## 6. Model layer (`ReceiptsModels`)

### 6.1 Providers

All providers conform to Foundation Models' `LanguageModel` protocol so a `LanguageModelSession`
can use any of them interchangeably.

| Provider | Context | Reasoning | Offline | Limits | Role |
|---|---|---|---|---|---|
| `SystemLanguageModel` (on-device) | ~4K | none | yes | none | Parse, classify, route, entailment checks |
| `PrivateCloudComputeLanguageModel` | ~32K | light/moderate/deep | no | per-user daily quota; **requires the PCC entitlement on the signing team** | Synthesis and filing-question loop in the signed app; PCC experiments via the host app (§6.5) |
| `MLXProvider` (local, this repo) | model-dependent | model-dependent | yes | none | Batch profile, offline synthesis, bench comparisons |
| Partner/third-party providers | varies | varies | no | provider terms | Bench comparisons only by default |

> ⚠ **PCC is optional everywhere.** Apple requires the managed PCC entitlement to *develop* with
> PCC, not only to ship: a build without it fails when the model is constructed. Eligible developers
> can test via TestFlight or ad hoc distribution; PCC does not currently work in simulators.
> Consequences: (1) anyone building this repo with their own team gets PCC only if their team has
> the entitlement; (2) SwiftPM command-line tools (`receipts`, `receiptsd`, `ReceiptsBench`) are
> assumed unable to use PCC, because they carry no provisioning profile (Q1); (3) every code path
> must work with PCC absent.

> ❓ **Custom provider capabilities.** Confirm which session features (tool calling, guided
> generation) a custom `LanguageModel` provider can support. If guided generation is unavailable
> for MLX, the provider validates output against the JSON Schema and retries once.

### 6.2 Profiles

A profile maps each pipeline step to a model and budget. Callers select a profile; pipelines never
name a model directly.

| Profile | Parse/route | Synthesis | Filing-question loop | Checker entailment | Intended caller |
|---|---|---|---|---|---|
| `local` (**default**) | on-device | MLX | MLX | on-device | CLI, testbench, anyone without the entitlement |
| `interactive` | on-device | PCC (moderate), fallback MLX | PCC (moderate), fallback MLX | on-device | Signed app (default there) |
| `interactive-offline` | on-device | MLX | MLX | on-device | App, no network |
| `batch-local` | on-device | MLX | MLX | on-device | `receiptsd` bulk calls |
| `bench:<name>` | configurable | configurable | configurable | configurable | Testbench |

Defaults: `receipts` CLI → `local`; `ReceiptsBench` → `local`; `receiptsd` → `batch-local`;
app → `interactive`. v0.1 release gates are measured on `local` (testbench §7).

Fallback order within a step: configured model → next model in profile's fallback list → fail the
step with a typed error. Fallbacks are recorded in the trace. A step MUST NOT silently use a model
with a smaller context than its budget.

**Local-only profiles.** `local`, `batch-local`, and `interactive-offline` are marked `localOnly`. A
`localOnly` profile can only contain providers that run on the device (on-device Foundation
Models, MLX, later Core AI). Profile validation rejects any network provider, and the provider
registry refuses to hand one to a `localOnly` session, so no configuration change or fallback can
send caller data to a network model.

### 6.3 Quota awareness

- Before a PCC step, check availability and quota. Unavailable for any reason (missing
  entitlement, ineligible device, simulator, Apple Intelligence off, system not ready, network) or
  quota reached → fall back per profile, record the reason in the trace, and add a limitation to
  the brief. A missing entitlement is detected once at startup and PCC is removed from the
  provider registry for the process, so it never reaches session construction.
- Each interactive capability declares its expected PCC request count (§10). The app shows it
  (`app-spec.md`).
- Batch profiles MUST NOT use PCC.

### 6.4 Later: Core AI provider

A `CoreAIProvider` running a locally exported model is planned after v0.1. It reuses the
`LanguageModel` conformance pattern from `MLXProvider` and is evaluated in the same model matrix.

### 6.5 PCC host app (experiments only)

PCC results (E3, PCC cells of E2) come from `Bench/PCCHost`, a minimal macOS app target signed by
the maintainer's team with the PCC entitlement. Its build settings come from
`Config/PCCHost.xcconfig` (bundle ID `$(BUNDLE_ID_PREFIX).Receipts.PCCHost`); see
`docs/development-setup.md`. It links `ReceiptsKit`, reads the same datasets
and cassettes as `ReceiptsBench`, and writes results in the same format with provenance noting
`requiresEntitlement: true`. It is built and run only by people whose team holds the entitlement;
the repo works without it.

---

## 7. Context budgets

Budgets are per step, enforced by the orchestrator before each model call. If assembled context
exceeds the budget, the **selector** trims lowest-ranked evidence; it never truncates mid-excerpt.

| Step | Default model | Budget (input) | Output cap | Contents |
|---|---|---|---|---|
| `parse` | on-device | 1,000 | 200 | User text + intent schema |
| `route` (Filing question) | on-device | 2,500 | 300 | Question + filing list (metadata only) + section titles |
| `select` | tool (no model) | — | — | Ranks evidence by relevance + recency |
| `summarize.section` | on-device | 3,000 | 400 | One section excerpt + question |
| `synthesize` | MLX (`local`) / PCC (`interactive`) | 12,000 | 1,500 | Selected evidence excerpts + typed values + instructions |
| `loop.step` (Filing question) | MLX (`local`) / PCC (`interactive`) | 8,000 per call, 24,000 total | 600 | Tool results so far |
| `check.entailment` | on-device | 1,500 per claim | 50 | One claim + its cited excerpts |

Rules:

- **Excerpts, not documents.** The largest unit any model sees is one section excerpt (≤ 1,200
  characters) or a ranked set of them.
- **Typed values travel separately.** Numbers go into the prompt as a structured block
  (`name=value unit period evidenceID`), so the model copies rather than reads them from prose.
- **Diff before reading.** *What changed* compares the current and prior section paragraph by
  paragraph (normalized text hash, then similarity) and sends only added or materially changed
  paragraphs.
- **Budget usage is traced** for every step (§5.8).

---

## 8. Claim checker

Runs after synthesis, before anything is returned. It is a verification step with measured error
rates (testbench §5), not a proof of truth.

### 8.1 Steps

1. **Structure check.** Output parses against the schema; every `evidenceID` exists in the gathered
   evidence set; numeric and date claims carry at least one `Assertion`. Failures → claim dropped
   (`reason: unknownEvidence` or `missingAssertion`).
2. **Assertion check (deterministic).** For each `Assertion`, the cited evidence must contain a
   `TypedValue` that matches **all** of concept, entity, period, and unit, and whose value matches
   after normalization (scale words, rounding to stated precision, percentage vs fraction). A
   revenue figure from the annual period cited as quarterly fails here. → `assertionMismatch`.
3. **Text–assertion consistency (deterministic).** Every number and date in the claim text must
   correspond to one of the claim's assertions. A number in the text with no assertion →
   `unassertedValue`.
4. **Temporal check.** Every cited evidence item has `publishedAt ≤ asOf`. Violation → the request
   fails with an internal error and the trace is flagged (a data-layer bug, not a model error).
5. **Support check (model judge).** Runs on qualitative and event claims, and on numeric claims
   whose evidence is prose (`kind: .filingText`) rather than structured data. Given the claim and
   only its cited excerpts: `supported | unsupported | unclear`. `unsupported` → dropped.
   `unclear` → dropped unless every assertion passed step 2. Numeric claims fully backed by
   structured evidence (`xbrlFact`, `computedStat`, `callerFact`) skip the judge; the structured
   match in step 2 is stronger than a model judgment and the testbench measures that choice.
6. **Causation check** (*Explain a move*). Claims stating or implying that an event caused a move
   require `explanation == .documented` and an excerpt in which the source itself attributes or
   reports the cause. Otherwise → dropped (`reason: causalOverreach`).
7. **Advice check.** Output is screened by the refusal classifier (§9) as a final gate. → dropped
   (`reason: advice`), traced.
8. **Headline and status.** `headlineClaimID` must reference a surviving claim; if the headline
   claim was dropped, the highest-ranked surviving claim becomes the headline and the brief is
   marked `.partial`. If more than 40% of claims are dropped, `.partial`. If none survive,
   `.insufficientEvidence`. `coverage.status != .complete` also forces at least `.partial`.

### 8.2 What the checker cannot catch

- **Wrong or missing evidence.** It verifies claims against what was gathered, not that the right
  evidence was gathered. Retrieval is measured separately (testbench §5).
- **Omission.** Dropping claims raises precision but can make an answer useless. Completeness is
  measured against gold key facts (testbench §5) and gated alongside supported-claim rate.
- **Judge error.** The model judge is calibrated against human labels (testbench §4.10).

### 8.3 Relationship to toulmin

The support check (step 5) is an interface (`SupportJudge`). v0.1 ships an on-device judge. A
toulmin-backed judge can be added later without changing the checker contract.

## 9. Refusals and untrusted content

### 9.1 Advice refusal

- **Input side.** The `parse` step classifies each request. Requests for recommendations, price
  targets, entries/exits, sizing, allocation, or future price predictions return
  `status: .refused` with a short reason and up to two factual alternatives ("I can show what's
  scheduled for this company in the next 30 days").
- **Output side.** The advice check in §8.1 step 5.
- **Policy file.** Refusal categories and example phrasings live in
  `Sources/ReceiptsCore/Policy/refusal.json`, versioned, and mirrored in the testbench refusal set.

### 9.2 Filings are untrusted input

Filing text is data. Excerpts are wrapped in delimiters in every prompt, instructions inside them
are ignored, and the model is told so. A testbench set includes filings with planted
instruction-like text.

---

## 10. Pipelines (`ReceiptsCore`)

Every pipeline: **parse → gather → select → synthesize → check → emit**. Gather is tool-only and
records coverage as it goes.

| Capability | Release | Gather (tools, cheapest first) | Model steps | Expected PCC requests (interactive) |
|---|---|---|---|---|
| Filing question | v0.1 | filing list; section titles | `route` (on-device), bounded loop (≤ 6 tool calls), synthesize | 2–4 |
| What changed | v0.1 | current and prior section; paragraph diff | synthesize over diff only | 1 |
| Upcoming | v0.1 | filing metadata (DEF 14A, DEFM14A, SC TO, 8-K dates); earnings cadence from prior 2.02 filings; stated dates in recent 8-Ks | synthesize (summaries only; dates are tool-derived) | 1 |
| Catalyst list | v0.1 | as Upcoming | per-event summary (on-device) | 0 |
| Material events scan | v0.1 | filing metadata in window; sections for stated facts; going-concern text search in latest 10-Q/10-K | per-event summary and fact extraction (on-device) | 0 |
| Overview | v0.2 | price stats (90d, 1y); filing list last 90d; material events; upcoming catalysts | synthesize | 1 |
| Explain move | v0.2 | bars around date (gap %, volume multiple vs 30d); filings accepted in [D−3 trading days, D+1]; 8-K items; Ex. 99.1 sections | optional `summarize.section` (on-device); classify explanation kind; synthesize | 1 |
| Narrate | v0.2 | caller facts; optional material events | synthesize (batch profile: MLX) | 0 in batch, 1 interactive |

### 10.1 Deterministic tools

| Tool | Returns (as Evidence) |
|---|---|
All tools run inside the request's `AsOfScope` and report to its `CoverageRecorder`. In the
tool-calling loop the model refers to filings by the handles `listFilings` returned; an unknown or
out-of-scope handle is an error, never a fetch.

| Tool | Release | Returns (as Evidence) |
|---|---|---|
| `resolveTicker(text)` | v0.1 | Ticker, CIK, company name (via ticker history at `asOf`); candidates if ambiguous |
| `listFilings(cik, window, forms?)` | v0.1 | Filing handles with metadata incl. 8-K items |
| `getSection(filing, item)` | v0.1 | Section text split into paragraph excerpts with IDs |
| `searchSections(filing, query)` | v0.1 | Ranked paragraph excerpts (BM25 in v0.1; embeddings optional later) |
| `xbrlFacts(cik, concepts)` | v0.1 | Reported values with concept, period, unit, and accession |
| `earningsCadence(cik)` | v0.1 | Estimated next earnings window from prior 2.02 timing |
| `diffSections(current, prior)` | v0.1 | Added/changed/removed paragraphs |
| `priceStats(cik, window)` | v0.2 | Range, return, volatility, max drawdown, largest daily moves, volume stats, trend slope (split-aware) |
| `moveAround(cik, date)` | v0.2 | Gap %, day change %, volume multiple, prior/next session context |

### 10.2 Filing-question loop

Tool-calling session with only `listFilings`, `getSection`, `searchSections`, `xbrlFacts`
available. Hard limits: 6 tool calls, 24,000 input tokens total, 60 seconds wall clock. On any
limit, the loop stops and synthesis runs on what was gathered, with a limitation noted. If nothing
relevant was found, the status is `.insufficientEvidence`; the agent MUST NOT answer from general
knowledge.

### 10.3 Explaining a move: explanation kinds

The explain-move pipeline classifies its answer before synthesis (on-device, with the candidate
evidence):

| Kind | Requires | How the brief words it |
|---|---|---|
| `documented` | An excerpt in the window that reports the triggering event or attributes the move (e.g., an earnings release with a guidance cut, an offering priced that day) | States the event and cites it; may say the filing reported it the same day |
| `contributingEvent` | A material event in the window, not attributed to the move by any source | "On the same day, the company filed …" — no causal verbs |
| `timingOnly` | Filings in the window, none relevant to the move | Lists them as context and says none explains the move |
| `none` | No filings in the window | Says no filing-based explanation was found; notes the no-news limitation |

Causal language is enforced by checker step 6. The testbench measures overreach (§5).

---

## 11. `receiptsd` service API (v0.2)

### 11.1 Runtime

- macOS launchd user agent. Binds `127.0.0.1:8742` by default (configurable). Optional additional
  bind address for a private network; never `0.0.0.0` by default.
- Auth: `Authorization: Bearer <token>`; token generated at first run, stored in Keychain, printed
  once with `receiptsd token --show`.
- Profile per request (`profile` field), default `batch-local` (local-only, §6.2). Requests for a
  profile using PCC are rejected unless PCC availability is confirmed (§6.1).
- All state (cache, traces, token) lives under `~/Library/Application Support/Receipts/`, never in
  the working tree of any repository. Paths are not configurable to locations inside a git
  working tree: `receiptsd` refuses to start if its data directory is inside one.
- Concurrency: requests are queued; at most N concurrent model calls per provider (default 1 for
  MLX).

### 11.2 HTTP endpoints

Request and response bodies are the envelopes in §5.10.

| Method + path | Body → Response |
|---|---|
| `GET /v1/health` | → `{status, version, schemaVersion, providers: [{name, available, localOnly}], cache: {...}}` |
| `POST /v1/brief` | `Query` + `profile` + `retain` → `Brief`. With `Accept: text/event-stream`, streams events (§11.3); the last event is the `Brief` |
| `POST /v1/catalysts` | `CatalystsRequest` → `CatalystsResponse` |
| `POST /v1/events` | `EventsRequest` → `EventsResponse` |
| `POST /v1/narrate` | `NarrateRequest` → `NarrateResponse` |
| `GET /v1/traces/{id}` | → `Trace` (only for requests with `retain: true`) |

`retain` defaults to `true`. With `retain: false`, the service keeps no trace, no copy of the
request body, and no caller facts; it records only an anonymous counter (capability, status,
latency). The response then has no `traceID`.

Errors: RFC 9457 problem JSON with a stable `type` (e.g., `…/errors/unknown-ticker`,
`…/errors/quota-exhausted`, `…/errors/upstream-unavailable`). Upstream failures that still allow a
partial answer return 200 with `coverage.status = partial`; failures that allow no answer return
200 with `coverage.status = unavailable` and empty results, so clients handle one shape.

### 11.3 Streaming events

`step.started`, `tool.called`, `evidence.added`, `step.finished`, `claim.checked`, `brief`.
Each carries `traceID`, step name, and a small payload. The app uses the same event stream
in-process.

### 11.4 MCP

`receiptsd mcp` serves MCP over stdio with tools `research_brief`, `list_catalysts`,
`material_events`, `narrate`, using the same envelopes (§5.10). Intended for desktop agents.

### 11.5 Compatibility contract

- Semver on `schemaVersion`. Minor versions add optional fields only.
- `/v1` paths stay stable for the life of schema major version 1.
- Each release publishes the JSON Schemas as release assets.

---

## 12. Observability

- Every request with `retain: true` produces a `Trace` (§5.8), stored in SQLite under
  `~/Library/Application Support/Receipts/`, retained 30 days by default.
- Traces record provenance: model IDs and versions, OS build, prompt template hashes, inference
  settings, and data-source response hashes.
- `receipts trace <id>` pretty-prints a trace: steps, models, budget use, evidence, coverage,
  dropped claims.
- Aggregate counters exposed at `/v1/health` (v0.2): requests by capability and status, coverage
  status counts, mean latency, PCC requests, dropped-claim rate.

## 13. Security and privacy

- No accounts, no telemetry. Nothing leaves the device except EDGAR requests, price-provider
  requests, and PCC model requests (which are handled under Apple's PCC privacy model).
  `localOnly` profiles send nothing to any model service.
- Provider API keys live in Keychain, never in files or logs. Logs redact any field whose name
  contains `key`, `token`, `secret`, or `password` (unit-tested).
- `receiptsd` binds to loopback by default and requires a bearer token.

### 13.1 Data classes

| Class | Examples | Where it lives | May be published? |
|---|---|---|---|
| **Benchmark data** | Datasets, EDGAR cassettes, bench results produced from them | Repo (`Bench/`) | Yes, after review, and only files on the publication allowlist (testbench §8) |
| **Interactive research** | App history, CLI traces | Device only (`Application Support`, app container) | No |
| **Service requests** | `receiptsd` request bodies, caller facts, their traces | `Application Support` only; omitted entirely with `retain: false` | No. Never converted into fixtures, cassettes, or datasets |

Bench tooling refuses to import anything from `Application Support` into `Bench/`.

## 14. Build phases

| Phase | Release | Builds | Done when |
|---|---|---|---|
| 0 | — | Starting point: the maintainer's machine passes `scripts/check-setup.sh` (the same check every contributor uses); optional accounts recorded (Apple Developer account, Small Business Program, PCC entitlement request, app signing config, price-provider key) | `scripts/check-setup.sh` passes; optional items recorded |
| 1 | v0.1 | JSON Schemas for all objects and envelopes (§5), Swift types, round-trip tests, CI decision | Round-trip passes for every schema and example |
| 2 | v0.1 | EDGAR data layer: submissions, archives, XBRL, ticker history, section splitter, `AsOfScope`, cache, cassettes, coverage recording | Fixture tests pass, including as-of, accession-scope, restatement, and coverage-gap cases |
| 3 | v0.1 | Deterministic EDGAR tools + evidence model; testbench skeleton with first retrieval cases | Tools return Evidence with stable IDs and coverage; bench runs in replay mode |
| 4 | v0.1 | Model layer: on-device and MLX providers; PCC provider behind availability/entitlement detection; profiles with `local` default and `localOnly` enforcement; budgets; tracing | Smoke prompt on `local`; with PCC unavailable, `interactive` falls back and records why; network provider rejected by `localOnly` profiles |
| 5 | v0.1 | v0.1 pipelines, checker (assertions, judge, causation, advice), refusals; CLI `receipts brief|catalysts|events|trace` | CLI produces checked briefs with coverage for all v0.1 capabilities on fixture data |
| 6 | v0.1 | Testbench v1 on `local`: v0.1 datasets incl. held-out, completeness, judge calibration; E1, E4. PCC host app (§6.5) and E3 if the entitlement has been granted | Baseline report committed; v0.1 gates evaluated on `local` |
| 7 | **v0.1** | Release: README with results and checker examples, schemas published | v0.1 release gates met (testbench §7) |
| 8 | v0.2 | Price provider, unadjusted bars + splits, exchange calendar; Overview, Explain move (explanation kinds), Narrate | Fixture tests incl. split and early-close cases; v0.2 datasets seeded |
| 9 | v0.2 | `receiptsd`: HTTP/SSE, MCP, launchd plist, token auth, `retain`, data directory rules | Contract tests against envelope schemas pass |
| 10 | **v0.2** | E2 model matrix; release | v0.2 gates met |
| 11 | **v0.3** | App (see `app-spec.md`, phases A1–A5) | App phases done |
| — | v0.4 | Core AI provider, more providers, expanded evaluation | Planned after v0.3 |

Each phase's skill lists exact steps and a test checklist; the phase is complete only when every
item passes. Claude Code then proposes commits (`/commit-plan`); the maintainer commits.

**Phase skills are written just in time and always committed.** Phases 0–2 have hand-written
skills. At the end of each later phase, Claude Code drafts (or reviews) the next phase's skill
from this table, the referenced sections, and what was actually built; the maintainer reviews it
and commits it with that phase's work. Each completed phase is tagged `phase-N-done`, so the
inputs and acceptance criteria for any phase can be recovered with one checkout.

## 15. Open questions (tracked)

| # | Question | Needed by |
|---|---|---|
| Q1 | Can a SwiftPM command-line tool (CLI, `receiptsd`, bench) use PCC at all? Assumed **no**; designs do not depend on it. Revisit only if Apple documents a path | Phase 9 |
| Q2 | Tool calling and guided generation support for custom `LanguageModel` providers | Phase 4 |
| Q3 | Token-usage reporting per provider | Phase 4 |
| Q4 | Price provider choice, limits, and redistribution terms | Phase 8 |
| Q5 | Which local model(s) for `MLXProvider` (decided by bench E2; provisional pick in Phase 4) | Phase 10 |
| Q6 | Name conflict check for "Receipts" (App Store, GitHub, trademarks) | Phase 7 |
