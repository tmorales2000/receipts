import Foundation

// schemas/query.schema.json — agent-spec.md §5.1

public struct Query: Codable, Sendable, Hashable {
    /// Resolved, uppercase.
    public var ticker: String
    public var intent: Intent
    public var asOf: Date
    /// Required for `.filingQuestion` (enforced by the pipeline).
    public var question: String?
    /// `.explainMove`.
    public var date: Interval?
    /// `.upcoming` (pipeline default 30).
    public var horizonDays: Int?
    /// `.whatsChanged` (pipeline default: latest 10-Q/10-K).
    public var form: String?
    /// `.whatsChanged` (pipeline default `1A`).
    public var section: String?

    public init(
        ticker: String, intent: Intent, asOf: Date, question: String? = nil,
        date: Interval? = nil, horizonDays: Int? = nil, form: String? = nil,
        section: String? = nil
    ) {
        self.ticker = ticker
        self.intent = intent
        self.asOf = asOf
        self.question = question
        self.date = date
        self.horizonDays = horizonDays
        self.form = form
        self.section = section
    }
}

public enum Intent: String, Codable, Sendable, Hashable, CaseIterable {
    case overview, explainMove, upcoming, filingQuestion, whatsChanged
}
