# Receipts — Mac + iOS App Specification

**Version:** 0.3 (draft) · **Date:** December 2026 · **Release:** v0.3 · **Depends on:** `agent-spec.md` (schemas,
pipelines, profiles), `testbench-spec.md` (voice and UI-adjacent evals)

---

## 1. Purpose

A native SwiftUI app for macOS and iOS where a person asks research questions about a stock, by
voice or text, and gets a checked brief they can audit claim by claim. It is the primary way
outsiders experience the agent.

The app runs the agent **in-process** by linking `ReceiptsKit`. It does not require `receiptsd`
or any server of our own.

## 2. Non-goals

- No watchlists with alerts, no price notifications, no portfolio tracking, no trading links.
- No advice UI: no "bullish/bearish" badges, no ratings, no targets.
- No accounts or sync service. History stays on the device (optional iCloud sync via SwiftData
  is a later decision).

## 3. Platforms

- iOS 27+ (iPhone), macOS 27+. iPad runs the iOS build. Single multiplatform Xcode target where
  practical; platform-specific views where layout differs.
- Apple Intelligence–capable devices for Foundation Models. On ineligible devices the app shows
  an explanatory screen and offers the `interactive-offline` profile only where a local model is
  installed (macOS).

### 3.1 Build configuration

The app target uses `Config/App.xcconfig`, which includes `Config/Base.xcconfig`, which includes
the git-ignored `Config/Local.xcconfig` (team, bundle ID prefix, PCC opt-in). The bundle ID is
`$(BUNDLE_ID_PREFIX).Receipts`. PCC code is compiled only under `#if PCC_ENABLED`, and the PCC
entitlements file is used only when `RECEIPTS_PCC_ENABLED = YES`. No personal value is ever set in
the Xcode project itself. Details: `docs/development-setup.md`.

**SEC contact.** For a distributed app, the publisher is the operator SEC would contact, so the
app sends one contact compiled in from `RECEIPTS_SEC_USER_AGENT` (set in `Local.xcconfig`, exposed
to code through the Info.plist key `ReceiptsSECUserAgent = $(RECEIPTS_SEC_USER_AGENT)`, added in
A1). Users are not asked for one. If the value is empty, Settings requires the user to enter it
before any EDGAR request. Client-side rate limiting and caching are mandatory here: every
installed copy shares the publisher's identity.

## 4. Screens

### 4.1 Ask

- One input field with a microphone button. Placeholder rotates through example questions, one
  per capability.
- Optional **As of** control (date picker, default "Now"). When set, a persistent banner shows
  "Viewing as of <date>" on every result screen.
- Submitting shows the **progress view** in place.

### 4.2 Progress (streamed)

- Live list driven by the agent's event stream (`agent-spec.md` §11.3): "Resolving ticker",
  "Listing filings (12 found)", "Reading 8-K Item 2.02", "Checking 7 claims".
- Each finished step is collapsible, showing tools called and evidence added.
- Cancel button. Cancellation stops the pipeline and records a cancelled trace.

### 4.3 Brief

- **Headline** at top (the claim referenced by `headlineClaimID`), then claims as a list. Each
  claim shows a small receipt count.
- **Coverage line** under the headline: "Checked 14 filings" when complete; "Partial: 2 filings
  could not be retrieved" (tap for the gaps) when partial; a clear "Couldn't reach SEC EDGAR"
  state when unavailable. An empty result is never shown without its coverage.
- **Explain a move** shows the explanation kind in plain words ("The company's filing reports…",
  "Filed the same day; not stated as the cause", "No filing explains this move").
- Tapping a claim opens its **receipts**: evidence excerpt (exact span), source (form, item,
  accession, acceptance time), and a link to the filing on SEC.gov.
- **Status banner** for `.partial`, `.insufficientEvidence`, `.refused`.
- **Limitations** section (e.g., "Filings-based; no news coverage") always visible, not hidden in
  a disclosure.
- **"What the checker removed"** disclosure listing dropped claims and reasons. This is a
  deliberate transparency feature and a strong demonstration of the design.
- Footer: model profile used, model calls, PCC requests, elapsed time. Tap for full trace.

### 4.4 History

- Past briefs (SwiftData), searchable by ticker and text. Opening one shows the stored brief as it
  was, with its `asOf`. "Re-run now" creates a new brief.

### 4.5 Settings

| Setting | Notes |
|---|---|
| Price data provider + API key | Key stored in Keychain; link to provider signup |
| SEC contact (advanced) | Normally hidden: the app sends the contact compiled in at build time (§3.1). Shown, and required, only when the build has none (for example, someone else's build from source) |
| Model profile | `interactive` (default; PCC when available, otherwise on-device + local model) / `interactive-offline` (macOS, when a local model is installed) |
| Reasoning level for PCC | Light / Moderate (default) / Deep |
| Speak answers | Off by default |
| Show traces | Off by default; enables the trace footer and trace viewer |
| Clear cache / history | Destructive actions with confirmation |

### 4.6 PCC usage display

When PCC is in use, show the quota state persistently but quietly (e.g., in the Ask screen
toolbar): normal / approaching limit / limit reached, using the framework's quota status and its
built-in upgrade suggestion when offered. When the limit is reached, the app explains that
answers use the on-device model only and may be partial. Never a dismissible alert.

## 5. Voice input

### 5.1 Pipeline

1. **Speech → text** on device using the Speech framework's modern transcription APIs
   (`SpeechAnalyzer` / `SpeechTranscriber`; verify names against SDK). Live partial results
   appear in the input field.
2. **Text → Query** with the agent's `parse` step on the on-device model, using guided generation
   into the `Query` type (`agent-spec.md` §5.1).
3. **Ticker confirmation.** If ticker resolution is ambiguous or came from a company name, show a
   confirmation chip ("Peloton (PTON)?" style, with alternatives) before running. Exact
   ticker matches run immediately.

### 5.2 Vocabulary

- Supply company names and tickers from the cached EDGAR ticker map as contextual strings to the
  recognizer where the API supports it, prioritizing recently queried tickers.
- Spelled tickers ("N V D A") and spoken names ("Nvidia") both resolve.

### 5.3 Spoken answers

When enabled, read the headline and claims with `AVSpeechSynthesizer`, then offer "Want the
sources?" which reads receipt sources (form, item, date), not full excerpts.

## 6. Accessibility

VoiceOver is a first-class target, tested throughout development, not audited at the end.

- Every claim row is one accessibility element: text, then "N sources", with a custom action
  "Show sources".
- Progress steps announce completion with a polite announcement, never interrupting speech.
- Charts (price range sparkline in Overview) have an audio graph or a text summary.
- Dynamic Type to the largest sizes without truncating claims. Full keyboard navigation on macOS.

## 7. Architecture

```
SwiftUI views
   │  observes
AskViewModel (@Observable, @MainActor)
   │  async stream of AgentEvent
ReceiptsKit.Agent (actor)  ── profile: interactive
   ├── ReceiptsData (EDGAR, prices, cache in app container)
   └── ReceiptsModels (SystemLanguageModel, PrivateCloudComputeLanguageModel, MLXProvider on macOS)
SwiftData: BriefRecord (Brief JSON + metadata), for History only
```

- The agent exposes `func run(_ query: Query, profile: Profile) -> AsyncThrowingStream<AgentEvent, Error>`;
  the final event carries the `Brief`.
- Briefs are stored as their JSON encoding plus indexed metadata, so stored history always matches
  the schema version that produced it.
- History and traces stay in the app container. They are interactive research data
  (agent-spec §13.1) and are never exported into benchmark fixtures.
- No network access other than EDGAR, the price provider, and PCC.

## 8. Build phases (agent-spec Phase 11, release v0.3)

| Phase | Builds | Done when |
|---|---|---|
| A1 | Create the Xcode project wired to `Config/App.xcconfig` (development-setup §4.3; no target-level team or bundle ID), app shell, Settings, in-process agent, text Ask → Brief (no streaming) | Ask "What's AAPL been doing?" returns a checked brief with coverage on device |
| A2 | Streaming progress, receipts view, dropped-claims disclosure, trace footer | All brief elements render from a live run and from a stored fixture |
| A3 | Voice input, ticker confirmation, spoken answers | Voice ticker eval (testbench §4.12) meets its gate on device |
| A4 | History, As-of mode, PCC quota UI, offline profile on macOS | Quota states verified with Xcode's simulated quota options; PCC paths verified on a physical device (PCC does not currently work in simulators) |
| A5 | Accessibility pass with VoiceOver, Dynamic Type, keyboard nav; TestFlight | VoiceOver walkthrough script passes; TestFlight build installed |

## 9. Open questions

| # | Question | Needed by |
|---|---|---|
| AQ1 | ~~Does the PCC entitlement apply to TestFlight builds?~~ Resolved: Apple supports testing PCC via TestFlight and ad hoc distribution for eligible developers; development builds need the entitlement too. | — |
| AQ4 | Without the entitlement (e.g., someone building from source), the app must run on `interactive-offline` / on-device only, with a clear notice. Confirm the failure mode is a catchable error, not a crash, and gate PCC construction accordingly. | A1 |
| AQ2 | Contextual vocabulary support in the current transcription API | A3 |
| AQ3 | App Store distribution vs TestFlight-only for v0.1 | A5 |
