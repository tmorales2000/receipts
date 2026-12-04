import Foundation
@testable import ReceiptsCore

/// Populated and minimal sample values for every schema type. Synthetic data only.
///
/// Dates are whole milliseconds (never `Date()`): the wire format keeps milliseconds, so finer
/// precision would not round-trip exactly.
enum Samples {
    static func ms(_ milliseconds: Int64) -> Date { ReceiptsJSON.Timestamp.date(milliseconds: milliseconds) }

    static let asOf = ms(1_733_313_600_123)            // 2024-12-04T12:00:00.123Z
    static let accepted = ms(1_730_841_912_000)        // 2024-11-05T21:25:12.000Z
    static let periodStart = ms(1_719_792_000_000)     // 2024-07-01
    static let periodEnd = ms(1_727_654_400_000)       // 2024-09-30
    static let period = Interval(start: periodStart, end: periodEnd)

    static let cik = "0000320193"
    static let accession = "0000320193-24-000123"

    // Evidence
    static let typedValue = TypedValue(
        name: "us-gaap:Revenues", value: Decimal(string: "94930000000")!, date: accepted,
        unit: "USD", period: period
    )
    static let sourceRef = SourceRef(
        provider: "edgar",
        url: "https://www.sec.gov/Archives/edgar/data/320193/000032019324000123/ex99-1.htm",
        accession: accession, parameters: ["exhibit": "99.1"]
    )
    static let evidence = Evidence(
        id: "edgar:\(accession)#ex99.1:p3", kind: .filingText, source: sourceRef,
        publishedAt: accepted, excerpt: "Revenue for the quarter was $94.9 billion.",
        values: [typedValue]
    )

    // Coverage
    static let sourceCheck = SourceCheck(source: "edgar.filing", itemsExpected: 4, itemsRetrieved: 3)
    static let gap = CoverageGap(source: "edgar.filing", reason: .fetchFailed, detail: accession)
    static let coverage = Coverage(
        status: .partial, window: period, sourcesChecked: [sourceCheck], gaps: [gap]
    )
    static let coverageMinimal = Coverage(status: .complete)

    // Query
    static let query = Query(
        ticker: "BRK.B", intent: .whatsChanged, asOf: asOf, question: "What changed?",
        date: period, horizonDays: 30, form: "10-Q", section: "1A"
    )
    static let queryMinimal = Query(ticker: "AAPL", intent: .overview, asOf: asOf)

    // Brief
    static let check = CheckResult(
        structure: .passed, assertions: .passed, textConsistency: .passed, temporal: .passed,
        support: .supported, causation: .skipped, advice: .passed
    )
    static let checkMinimal = CheckResult(
        structure: .passed, assertions: .skipped, textConsistency: .passed, temporal: .passed,
        advice: .passed
    )
    static let assertion = Assertion(
        concept: "us-gaap:Revenues", entity: cik, period: period, unit: "USD",
        value: Decimal(string: "94930000000")!, date: accepted, evidenceID: evidence.id
    )
    static let assertionMinimal = Assertion(
        concept: "event_date", entity: cik, unit: "date", evidenceID: evidence.id
    )
    static let claim = Claim(
        id: "c1", text: "Quarterly revenue was $94.9 billion.", kind: .numeric,
        assertions: [assertion], evidenceIDs: [evidence.id], check: check
    )
    static let dropped = DroppedClaim(claim: claim, reason: .assertionMismatch, detail: "period")
    static let refusal = Refusal(
        category: "recommendation", reason: "Receipts does not give investment advice.",
        alternatives: ["Show scheduled events for the next 30 days."]
    )
    static let brief = Brief(
        query: query, status: .partial, headlineClaimID: "c1", claims: [claim],
        dropped: [dropped], evidence: [evidence], explanation: ExplanationKind.none,
        coverage: coverage, limitations: ["Filings-based; no news coverage."], refusal: refusal,
        traceID: "t-1"
    )
    static let briefMinimal = Brief(query: queryMinimal, status: .insufficientEvidence, coverage: coverageMinimal)
    static let briefRequest = BriefRequest(query: query, profile: "local", retain: false)
    static let briefRequestMinimal = BriefRequest(query: queryMinimal)

    // Events
    static let catalyst = CatalystEvent(
        ticker: "AAPL", type: .expectedEarnings, date: asOf, dateWindow: period, estimated: true,
        confidence: 0.6, summary: "Next earnings release is expected in late January.",
        evidenceIDs: [evidence.id]
    )
    static let catalystMinimal = CatalystEvent(
        ticker: "AAPL", type: .annualMeeting, date: asOf, estimated: false, confidence: 1,
        summary: "Annual meeting.", evidenceIDs: [evidence.id]
    )
    static let material = MaterialEvent(
        ticker: "AAPL", type: .earningsRelease, occurredAt: accepted, form: "8-K",
        items: ["2.02", "9.01"], facts: [typedValue], summary: "The company reported results.",
        evidenceIDs: [evidence.id]
    )
    static let materialMinimal = MaterialEvent(
        ticker: "AAPL", type: .offeringPricing, occurredAt: accepted, form: "424B5",
        summary: "Offering priced.", evidenceIDs: [evidence.id]
    )

    // Envelopes
    static let catalystsRequest = CatalystsRequest(
        ticker: "AAPL", asOf: asOf, horizonDays: 45, profile: "local", retain: false
    )
    static let catalystsRequestMinimal = CatalystsRequest(ticker: "AAPL", asOf: asOf)
    static let catalystsResponse = CatalystsResponse(
        events: [catalyst], evidence: [evidence], coverage: coverage, traceID: "t-2"
    )
    static let catalystsResponseMinimal = CatalystsResponse(coverage: coverageMinimal)
    static let eventsRequest = EventsRequest(
        ticker: "AAPL", asOf: asOf, lookbackDays: 90, profile: "batch-local", retain: true
    )
    static let eventsRequestMinimal = EventsRequest(ticker: "AAPL", asOf: asOf)
    static let eventsResponse = EventsResponse(
        events: [material], evidence: [evidence], coverage: coverage, traceID: "t-3"
    )
    static let eventsResponseMinimal = EventsResponse(coverage: coverageMinimal)

    // Narrate
    static let callerFact = CallerFact(
        name: "drawdown_30d", value: Decimal(string: "-12.5")!, date: asOf, unit: "pct",
        description: "Largest 30-day drawdown in the caller's data."
    )
    static let callerFactMinimal = CallerFact(name: "review_date", date: asOf, description: "Review date.")
    static let narrateRequest = NarrateRequest(
        ticker: "AAPL", asOf: asOf, facts: [callerFact], style: .short, includeFilings: true,
        profile: "batch-local", retain: false
    )
    static let narrateRequestMinimal = NarrateRequest(
        ticker: "AAPL", asOf: asOf, facts: [callerFactMinimal], style: .oneSentence,
        includeFilings: false
    )
    static let narrateResponse = NarrateResponse(
        text: "Quarterly revenue was $94.9 billion.", claims: [claim], dropped: [dropped],
        evidence: [evidence], coverage: coverage, traceID: "t-4"
    )
    static let narrateResponseMinimal = NarrateResponse(text: "", coverage: coverageMinimal)

    // Trace
    static let toolCall = ToolCallRecord(
        tool: "listFilings", arguments: ["cik": cik, "forms": "8-K"], evidenceIDs: [evidence.id],
        durationMs: 42, error: "timeout"
    )
    static let toolCallMinimal = ToolCallRecord(tool: "getSection", durationMs: 0)
    static let step = TraceStep(
        name: "synthesize", model: "mlx:example-model", budgetTokens: 12_000, inputTokens: 8_000,
        outputTokens: 600, estimatedTokens: true, toolCalls: [toolCall],
        evidenceAdded: [evidence.id], startedAt: asOf, durationMs: 1_500, error: "none"
    )
    static let stepMinimal = TraceStep(name: "select", startedAt: asOf, durationMs: 1)
    static let totals = Totals(
        inputTokens: 9_000, outputTokens: 700, modelCalls: 2, pccRequests: 0, toolCalls: 3,
        latencyMs: 2_000
    )
    static let quota = QuotaSnapshot(available: false, reason: "entitlementMissing", remaining: 0)
    static let quotaMinimal = QuotaSnapshot(available: true)
    static let modelRef = ModelRef(provider: "mlx", id: "example-model", version: "1")
    static let modelRefMinimal = ModelRef(provider: "onDevice", id: "system")
    static let provenance = Provenance(
        models: [modelRef], osBuild: "27C50", promptTemplateHashes: ["synthesize": "sha256:ab"],
        inferenceSettings: ["temperature": "0"], dataResponseHashes: ["submissions": "sha256:cd"],
        requiresEntitlement: false
    )
    static let provenanceMinimal = Provenance(osBuild: "27C50")
    static let trace = Trace(
        id: "t-1", query: query, profile: "local", steps: [step], totals: totals, quota: quota,
        provenance: provenance, coverage: coverage, outcome: .partial
    )
    static let traceMinimal = Trace(
        id: "t-2", query: queryMinimal, profile: "local", totals: Totals(),
        provenance: provenanceMinimal, coverage: coverageMinimal, outcome: .answered
    )
}
