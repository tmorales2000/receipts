# Receipts — Research Agent Specification

**Version:** 0.1 (draft) · **Date:** December 2026 · **Owner:** Tony Morales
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

## 1. How to use this document

Written for three readers: a Claude Code agent executing build phases, the maintainer supervising
the build, and an outside reader evaluating the design.

**For Claude Code.** Work phases in order (§14). Each phase has a slash command
(`/receipts:phaseN`) that points at the relevant sections. Schemas in §5 are normative: the JSON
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
receipt pointing at the exact evidence behind it.**

### 2.2 What it does

| Capability | Example question |
|---|---|
| **Overview** | "What's NVDA been doing, and what's coming up?" |
| **Explain a move** | "Why did PTON drop 12% on Oct 3?" |
| **Upcoming events** | "Anything scheduled for AAPL in the next 30 days?" |
| **Filing question** | "Does the latest 10-Q mention going-concern doubt?" |
| **What changed** | "What's new in their risk factors since last quarter?" |
| **Catalyst list** (programmatic) | Typed list of dated events for a ticker and horizon |
| **Material events scan** (programmatic) | Typed list of recent events that commonly cause large or discontinuous price moves |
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
5. **Receipts or it didn't happen.** A claim without verifiable evidence is removed before the
   caller sees it.
6. **Point-in-time by construction.** `asOf` filtering happens in the data layer, below the model,
   so the model cannot see the future even by mistake.
7. **Local-first, model-agnostic.** Default to Apple Foundation Models (on-device, then Private
   Cloud Compute). Any `LanguageModel`-conforming provider can be swapped in, including a local
   MLX or Core AI model. The testbench compares them on the same evals.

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
│   └── commands/receipts/       # _template.md, phase0.md … phase9.md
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
├── Bench/                        # testbench: Sources/ReceiptsBench, Datasets, Cassettes, Profiles, Results
├── scripts/                      # install-hooks.sh, hooks/pre-commit
├── .github/workflows/ci.yml
└── docs/
    └── decisions/                # architecture decision records
```

---

## 4. Data layer (`ReceiptsData`)

### 4.1 Sources

| Source | Used for | Key needed | Notes |
|---|---|---|---|
| SEC EDGAR submissions (`data.sec.gov/submissions/CIK##########.json`) | Filing list: form type, filing date, acceptance time, 8-K item codes, accession numbers, primary document | No | Requires descriptive `User-Agent` with contact email; ≤10 requests/s |
| EDGAR archives | Filing documents and exhibits (e.g., 8-K Ex. 99.1) | No | Same rules |
| EDGAR XBRL company facts (`data.sec.gov/api/xbrl/companyfacts/…`) | Reported financial figures with period and filing reference | No | Facts carry `filed` date and accession; used for as-of filtering |
| EDGAR ticker↔CIK map | Ticker resolution | No | Refreshed daily into cache |
| Price provider (pluggable) | Daily OHLCV bars | Depends on provider | v0.1 ships a Polygon/Massive provider (user's own key) and a fixture provider for tests |

> ⚠ **News is out of scope for v0.1.** Explanations rely on filings and press-release exhibits.
> This is stated plainly in the README and in briefs ("filings-based"). A `NewsProvider` protocol
> is reserved for later.

> ❓ **Free price data.** Polygon's free tier is the default. Before Phase 2, confirm its current
> limits are adequate for interactive use and decide whether a second provider is needed.

### 4.2 Interfaces

*Illustrative.*

```swift
public protocol FilingSource: Sendable {
    func filings(cik: CIK, asOf: Date) async throws -> [FilingRef]          // metadata only
    func document(_ ref: FilingRef, part: DocumentPart) async throws -> Document
}
public protocol FactsSource: Sendable {
    func facts(cik: CIK, concepts: [XBRLConcept], asOf: Date) async throws -> [ReportedFact]
}
public protocol PriceProvider: Sendable {
    func dailyBars(ticker: Ticker, from: Date, to: Date, asOf: Date) async throws -> [Bar]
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
| XBRL fact | Its `filed` date ≤ `asOf` date **and** its accession is visible |
| Daily bar for date D | D's session close (16:00 America/New_York) ≤ `asOf` |
| Ticker↔CIK mapping | Current map (known limitation: historical ticker changes; logged as a warning when detected) |

These filters MUST be applied inside the data layer, before anything reaches a tool result. No
API exists to fetch unfiltered data from inside a pipeline.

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
    public var headline: String               // one sentence, itself a checked claim
    public var claims: [Claim]                // only claims that passed the checker
    public var dropped: [DroppedClaim]        // claims removed by the checker, with reason
    public var evidence: [Evidence]           // everything cited by surviving claims
    public var limitations: [String]          // e.g. "filings-based; no news coverage"
    public var refusal: Refusal?              // set when status == .refused
    public var traceID: String
}
public struct Claim: Codable, Sendable {
    public var id: String
    public var text: String
    public var kind: ClaimKind                // .numeric, .date, .event, .qualitative
    public var evidenceIDs: [String]          // ≥ 1, all present in `evidence`
    public var check: CheckResult             // how it passed (§8)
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
    public var type: EventType
    public var occurredAt: Date               // acceptance time of the source filing
    public var disruption: Disruption         // .routine, .notable, .disruptive — deterministic by type (§5.6)
    public var summary: String                // one sentence, checked
    public var evidenceIDs: [String]
}
```

### 5.6 EventType and deterministic mapping

Event types come from filing metadata wherever possible, with no model involved.

| Source signal | `EventType` | `Disruption` |
|---|---|---|
| 8-K Item 2.02 | `earningsRelease` | notable |
| 8-K Item 1.01 / 1.02 | `materialAgreement` / `agreementTermination` | notable |
| 8-K Item 1.03 | `bankruptcy` | disruptive |
| 8-K Item 2.01 | `acquisitionOrDisposition` | disruptive |
| 8-K Item 3.01 | `delistingNotice` | disruptive |
| 8-K Item 3.02 | `unregisteredSale` | notable |
| 8-K Item 3.03 / 5.03 (split language detected) | `reverseSplit` | disruptive |
| 8-K Item 4.01 / 4.02 | `auditorChange` / `nonReliance` | notable / disruptive |
| 8-K Item 5.01 | `changeOfControl` | disruptive |
| 8-K Item 5.02 | `officerChange` | notable |
| 8-K Item 5.07 | `shareholderVoteResult` | routine |
| 8-K Item 7.01 / 8.01 | `regFD` / `otherEvent` | routine (model may upgrade to notable with receipt) |
| S-1, S-3, F-1, F-3 | `offeringRegistration` | notable |
| 424B1–424B5 | `offeringPricing` | disruptive |
| SC TO-T, SC TO-I, SC 14D9 | `tenderOffer` | disruptive |
| DEFM14A, PREM14A | `mergerVote` | disruptive |
| DEF 14A | `annualMeeting` | routine |
| SC 13D (new) | `activistStake` | notable |
| NT 10-Q, NT 10-K | `lateFiling` | notable |
| 10-Q/10-K text: "substantial doubt … going concern" | `goingConcern` | disruptive |
| Earnings cadence inference | `expectedEarnings` (estimated) | notable |

The model may **add** a summary and may **upgrade** `routine → notable` only with a cited
receipt. It may never downgrade, and never assign `disruptive`; that comes from the table.

### 5.7 Narrate

```swift
public struct NarrateRequest: Codable, Sendable {
    public var ticker: String
    public var asOf: Date
    public var facts: [CallerFact]            // name, value, unit, optional description
    public var style: NarrateStyle            // .oneSentence, .short (≤ 3 sentences)
    public var includeFilings: Bool           // also pull recent material events as context
}
public struct NarrateResponse: Codable, Sendable {
    public var schemaVersion: String
    public var text: String
    public var claims: [Claim]                // each cites callerFact:<name> or filing evidence
    public var dropped: [DroppedClaim]
    public var traceID: String
}
```

Caller facts become `Evidence(kind: .callerFact)`. The agent does not interpret what the facts
mean beyond their supplied `description`, and it applies the same advice refusal rules (§9) to
its own output: a narration MUST NOT read as a recommendation.

### 5.8 Trace

```swift
public struct Trace: Codable, Sendable {
    public var id: String
    public var query: Query
    public var profile: String                // model profile used (§6.2)
    public var steps: [TraceStep]
    public var totals: Totals                 // tokens in/out, model calls, PCC requests, tool calls, latency
    public var quota: QuotaSnapshot?          // PCC quota status when available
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

---

## 6. Model layer (`ReceiptsModels`)

### 6.1 Providers

All providers conform to Foundation Models' `LanguageModel` protocol so a `LanguageModelSession`
can use any of them interchangeably.

| Provider | Context | Reasoning | Offline | Limits | Role |
|---|---|---|---|---|---|
| `SystemLanguageModel` (on-device) | ~4K | none | yes | none | Parse, classify, route, entailment checks |
| `PrivateCloudComputeLanguageModel` | ~32K | light/moderate/deep | no | per-user daily quota | Synthesis, filing-question loop |
| `MLXProvider` (local, this repo) | model-dependent | model-dependent | yes | none | Batch profile, offline synthesis, bench comparisons |
| Partner/third-party providers | varies | varies | no | provider terms | Bench comparisons only by default |

> ❓ **PCC outside an app.** PCC requires a managed entitlement and is described for apps. Before
> Phase 4, confirm whether `receiptsd` (a command-line service) can use PCC at all. Until
> confirmed, `receiptsd` defaults to on-device + MLX.

> ❓ **Custom provider capabilities.** Confirm which session features (tool calling, guided
> generation) a custom `LanguageModel` provider can support. If guided generation is unavailable
> for MLX, the provider validates output against the JSON Schema and retries once.

### 6.2 Profiles

A profile maps each pipeline step to a model and budget. Callers select a profile; pipelines never
name a model directly.

| Profile | Parse/route | Synthesis | Filing-question loop | Checker entailment | Intended caller |
|---|---|---|---|---|---|
| `interactive` | on-device | PCC (moderate) | PCC (moderate) | on-device | App |
| `interactive-offline` | on-device | MLX | MLX | on-device | App, no network |
| `batch-local` | on-device | MLX | MLX | on-device | `receiptsd` bulk calls |
| `bench:<name>` | configurable | configurable | configurable | configurable | Testbench |

Fallback order within a step: configured model → next model in profile's fallback list → fail the
step with a typed error. Fallbacks are recorded in the trace. A step MUST NOT silently use a model
with a smaller context than its budget.

### 6.3 Quota awareness

- Before a PCC step, read the provider's quota status. If the limit is reached, fall back per
  profile and set `limitations` on the brief.
- Each interactive capability declares its expected PCC request count (§10). The app shows it
  (`app-spec.md`).
- Batch profiles MUST NOT use PCC.

### 6.4 Later: Core AI provider

A `CoreAIProvider` running a locally exported model is planned after v0.1. It reuses the
`LanguageModel` conformance pattern from `MLXProvider` and is evaluated in the same model matrix.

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
| `synthesize` | PCC | 12,000 | 1,500 | Selected evidence excerpts + typed values + instructions |
| `loop.step` (Filing question) | PCC | 8,000 per call, 24,000 total | 600 | Tool results so far |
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

Runs after synthesis, before anything is returned. Its job is to make the guarantee in §2.1 true.

### 8.1 Steps

1. **Structure check.** Output parses against the schema; every `evidenceID` exists in the
   gathered evidence set. Unknown IDs → claim dropped (`reason: unknownEvidence`).
2. **Value check (deterministic).** Extract every number, percentage, currency amount, and date
   from the claim text. Each MUST match a `TypedValue` in the cited evidence after normalization
   (units, scale words like "billion", rounding to stated precision, percentage vs fraction).
   Any unmatched value → dropped (`reason: valueMismatch`).
3. **Temporal check.** Every cited evidence item has `publishedAt ≤ asOf`. Violation → brief
   fails with an internal error (this indicates a data-layer bug, not a model error) and the
   trace is flagged.
4. **Support check (model).** Qualitative and event claims go to an on-device entailment judge:
   given the claim and only its cited excerpts, answer `supported | unsupported | unclear`.
   `unsupported` → dropped. `unclear` → kept only if a deterministic check also passed; otherwise
   dropped.
5. **Advice check.** Output is screened by the refusal classifier (§9) as a final gate. Any claim
   that reads as a recommendation → dropped (`reason: advice`), and the event is traced.
6. **Status.** If the headline is dropped, or more than 40% of claims are dropped, status becomes
   `.partial`. If no claims survive, `.insufficientEvidence`.

### 8.2 Relationship to toulmin

The support check (step 4) is an interface (`SupportJudge`). v0.1 ships an on-device judge. A
toulmin-backed judge can be added later without changing the checker contract.

> ⚠ The checker guarantees claims match their cited evidence. It does **not** guarantee the right
> evidence was gathered. Retrieval quality is measured separately in the testbench.

---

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

Every pipeline: **parse → gather → select → synthesize → check → emit**. Gather is tool-only.

| Capability | Gather (tools, cheapest first) | Model steps | Expected PCC requests (interactive) |
|---|---|---|---|
| Overview | price stats (90d, 1y); filing list last 90d; material events; upcoming catalysts | synthesize | 1 |
| Explain move | bars around date (gap %, volume multiple vs 30d); filings accepted in [D−3 trading days, D+1]; 8-K items; Ex. 99.1 sections | optional `summarize.section` (on-device); synthesize | 1 |
| Upcoming | filing metadata (DEF 14A, DEFM14A, SC TO, 8-K dates); earnings cadence from prior 2.02 filings; stated dates in recent 8-Ks | synthesize (summaries only; dates are tool-derived) | 1 |
| Filing question | filing list; section titles | `route` (on-device), bounded loop (≤ 6 tool calls), synthesize | 2–4 |
| What changed | current and prior section; paragraph diff | synthesize over diff only | 1 |
| Catalyst list | as Upcoming | per-event summary (on-device) | 0 |
| Material events scan | filing metadata in window; going-concern text search in latest 10-Q/10-K | per-event summary (on-device) | 0 |
| Narrate | caller facts; optional material events | synthesize (batch profile: MLX) | 0 in batch, 1 interactive |

### 10.1 Deterministic tools

| Tool | Returns (as Evidence) |
|---|---|
| `resolveTicker(text)` | Ticker, CIK, company name; candidates if ambiguous |
| `priceStats(ticker, window, asOf)` | Range, return, volatility, max drawdown, largest daily moves, volume stats, trend slope |
| `moveAround(ticker, date, asOf)` | Gap %, day change %, volume multiple, prior/next session context |
| `listFilings(cik, window, forms?, asOf)` | Filing metadata incl. 8-K items |
| `getSection(accession, item)` | Section text split into paragraph excerpts with IDs |
| `searchSections(accession, query)` | Ranked paragraph excerpts (BM25 in v0.1; embeddings optional later) |
| `xbrlFacts(cik, concepts, asOf)` | Reported values with period and accession |
| `earningsCadence(cik, asOf)` | Estimated next earnings window from prior 2.02 timing |
| `diffSections(current, prior)` | Added/changed/removed paragraphs |

### 10.2 Filing-question loop

Tool-calling session with only `listFilings`, `getSection`, `searchSections`, `xbrlFacts`
available. Hard limits: 6 tool calls, 24,000 input tokens total, 60 seconds wall clock. On any
limit, the loop stops and synthesis runs on what was gathered, with a limitation noted. If nothing
relevant was found, the status is `.insufficientEvidence`; the agent MUST NOT answer from general
knowledge.

---

## 11. `receiptsd` service API

### 11.1 Runtime

- macOS launchd user agent. Binds `127.0.0.1:8742` by default (configurable). Optional additional
  bind address for a private network; never `0.0.0.0` by default.
- Auth: `Authorization: Bearer <token>`; token generated at first run, stored in Keychain, printed
  once with `receiptsd token --show`.
- Profile per request (`profile` field), default `batch-local`. Requests for a profile using PCC
  are rejected unless PCC availability is confirmed (§6.1).
- Concurrency: requests are queued; at most N concurrent model calls per provider (default 1 for
  MLX).

### 11.2 HTTP endpoints

| Method + path | Body → Response |
|---|---|
| `GET /v1/health` | → `{status, version, schemaVersion, providers: [{name, available}], cache: {...}}` |
| `POST /v1/brief` | `Query` (+ `profile`) → `Brief`. With `Accept: text/event-stream`, streams events (§11.3), last event is the `Brief` |
| `POST /v1/catalysts` | `{ticker, asOf, horizonDays}` → `{schemaVersion, events: [CatalystEvent], evidence, traceID}` |
| `POST /v1/events` | `{ticker, asOf, lookbackDays}` → `{schemaVersion, events: [MaterialEvent], evidence, traceID}` |
| `POST /v1/narrate` | `NarrateRequest` → `NarrateResponse` |
| `GET /v1/traces/{id}` | → `Trace` |

Errors: RFC 9457 problem JSON with a stable `type` (e.g., `…/errors/unknown-ticker`,
`…/errors/quota-exhausted`, `…/errors/upstream-unavailable`).

### 11.3 Streaming events

`step.started`, `tool.called`, `evidence.added`, `step.finished`, `claim.checked`, `brief`.
Each carries `traceID`, step name, and a small payload. The app uses the same event stream
in-process.

### 11.4 MCP

`receiptsd mcp` serves MCP over stdio with tools `research_brief`, `list_catalysts`,
`material_events`, `narrate`, using the same schemas. Intended for desktop agents.

### 11.5 Compatibility contract

- Semver on `schemaVersion`. Minor versions add optional fields only.
- `/v1` paths stay stable for the life of schema major version 1.
- Each release publishes the JSON Schemas as release assets.

---

## 12. Observability

- Every request produces a `Trace` (§5.8), stored in SQLite, retained 30 days by default.
- `receipts trace <id>` pretty-prints a trace: steps, models, budget use, evidence, dropped claims.
- Aggregate counters exposed at `/v1/health`: requests by capability and status, mean latency,
  PCC requests (when applicable), dropped-claim rate.

---

## 13. Security and privacy

- No accounts, no telemetry. Nothing leaves the device except EDGAR requests, price-provider
  requests, and PCC model requests (which are handled under Apple's PCC privacy model).
- Provider API keys live in Keychain, never in files or logs. Logs redact any field whose name
  contains `key`, `token`, `secret`, or `password` (unit-tested).
- `receiptsd` binds to loopback by default and requires a bearer token.

---

## 14. Build phases

| Phase | Builds | Done when |
|---|---|---|
| 0 | Setup: Apple Developer account, App Store Small Business Program enrollment, PCC entitlement request, EDGAR contact string, price-provider key, repo, CLAUDE.md, slash commands | Accounts active; entitlement requested; repo has docs + CLAUDE.md |
| 1 | Package skeleton, JSON Schemas, Swift types, round-trip tests, CI | `swift test` green; schema round-trip passes for all types |
| 2 | Data layer: EDGAR client, XBRL, ticker map, section splitter, price provider, cache, cassettes, as-of filters | Fixture tests pass, including as-of and restatement cases |
| 3 | Deterministic tools + evidence model; testbench skeleton with first labeled retrieval cases | All tools return Evidence with stable IDs; bench runs in replay mode |
| 4 | Model layer: providers (on-device, PCC, MLX), profiles, budgets, tracing | Each provider answers a smoke prompt; budgets enforced; traces stored |
| 5 | Pipelines, checker, refusal; CLI `receipts brief|catalysts|events|narrate` | CLI produces checked briefs for all capabilities on fixture data |
| 6 | Testbench v1: full datasets, metrics, experiments E1–E4 | Baseline report committed; release gates evaluated |
| 7 | `receiptsd`: HTTP/SSE, MCP, launchd plist, token auth | Contract tests against schemas pass; health endpoint live |
| 8 | App (see `app-spec.md`) | App phases A1–A5 done |
| 9 | Public release v0.1: README with results table, demo recording, schemas published | Release gates in `testbench-spec.md` met |

Each phase's slash command lists exact steps and a test checklist; the phase is complete only
when every item passes.

---

## 15. Open questions (tracked)

| # | Question | Needed by |
|---|---|---|
| Q1 | Can a command-line service (`receiptsd`) use PCC? | Phase 4 |
| Q2 | Tool calling and guided generation support for custom `LanguageModel` providers | Phase 4 |
| Q3 | Token-usage reporting per provider | Phase 4 |
| Q4 | Free price data adequacy; second provider? | Phase 2 |
| Q5 | Which local model(s) for `MLXProvider` (decided by bench E2) | Phase 6 |
| Q6 | Final project name | Phase 9 |
