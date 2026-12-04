import Foundation

// schemas/catalyst-event.schema.json, schemas/material-event.schema.json — agent-spec.md §5.4–5.6

public struct CatalystEvent: Codable, Sendable, Hashable {
    public var ticker: String
    public var type: EventType
    /// `nil` only if `dateWindow` is set.
    public var date: Date?
    /// For estimated events.
    public var dateWindow: Interval?
    /// `true` when inferred (e.g. earnings cadence).
    public var estimated: Bool
    /// 0–1; 1.0 only for dates stated in a filing.
    public var confidence: Double
    /// One sentence, checked.
    public var summary: String
    public var evidenceIDs: [String]

    public init(
        ticker: String, type: EventType, date: Date? = nil, dateWindow: Interval? = nil,
        estimated: Bool, confidence: Double, summary: String, evidenceIDs: [String]
    ) {
        self.ticker = ticker
        self.type = type
        self.date = date
        self.dateWindow = dateWindow
        self.estimated = estimated
        self.confidence = confidence
        self.summary = summary
        self.evidenceIDs = evidenceIDs
    }
}

/// A filing event. Receipts does not rate how much an event matters.
public struct MaterialEvent: Codable, Sendable, Hashable {
    public var ticker: String
    public var type: EventType
    /// Acceptance time of the source filing.
    public var occurredAt: Date
    /// e.g. `8-K`, `424B5`.
    public var form: String
    /// 8-K item codes, if any.
    public var items: [String]
    /// Stated facts when present (e.g. offering amount, split ratio).
    public var facts: [TypedValue]
    /// One sentence, checked.
    public var summary: String
    public var evidenceIDs: [String]

    public init(
        ticker: String, type: EventType, occurredAt: Date, form: String, items: [String] = [],
        facts: [TypedValue] = [], summary: String, evidenceIDs: [String]
    ) {
        self.ticker = ticker
        self.type = type
        self.occurredAt = occurredAt
        self.form = form
        self.items = items
        self.facts = facts
        self.summary = summary
        self.evidenceIDs = evidenceIDs
    }
}

/// Deterministic classification of a filing event (agent-spec.md §5.6), never a prediction
/// of impact. Assigned from filing metadata; a model never assigns or changes it.
public enum EventType: String, Codable, Sendable, Hashable, CaseIterable {
    case earningsRelease            // 8-K 2.02
    case materialAgreement          // 8-K 1.01
    case agreementTermination       // 8-K 1.02
    case bankruptcy                 // 8-K 1.03
    case acquisitionOrDisposition   // 8-K 2.01
    case delistingNotice            // 8-K 3.01
    case unregisteredSale           // 8-K 3.02
    case reverseSplit               // 8-K 3.03 / 5.03 with split language
    case auditorChange              // 8-K 4.01
    case nonReliance                // 8-K 4.02
    case changeOfControl            // 8-K 5.01
    case officerChange              // 8-K 5.02
    case shareholderVoteResult      // 8-K 5.07
    case regFD                      // 8-K 7.01
    case otherEvent                 // 8-K 8.01
    case offeringRegistration       // S-1, S-3, F-1, F-3
    case offeringPricing            // 424B1–424B5
    case tenderOffer                // SC TO-T, SC TO-I, SC 14D9
    case mergerVote                 // DEFM14A, PREM14A
    case annualMeeting              // DEF 14A
    case activistStake              // SC 13D (new)
    case lateFiling                 // NT 10-Q, NT 10-K
    case goingConcern               // 10-Q/10-K going-concern language
    case expectedEarnings           // earnings cadence inference (estimated)
}
