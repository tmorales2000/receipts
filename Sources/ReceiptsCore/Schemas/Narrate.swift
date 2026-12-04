import Foundation

// schemas/narrate.schema.json — agent-spec.md §5.7 (v0.2)

public struct NarrateRequest: Codable, Sendable, Hashable {
    public var ticker: String
    public var asOf: Date
    /// At least one. Not checked against `asOf`; the caller is responsible for them.
    public var facts: [CallerFact]
    public var style: NarrateStyle
    /// Also pull recent material events as context.
    public var includeFilings: Bool
    public var profile: String?
    /// Defaults to `true`; `false` keeps the request and facts out of traces.
    public var retain: Bool

    public init(
        ticker: String, asOf: Date, facts: [CallerFact], style: NarrateStyle,
        includeFilings: Bool, profile: String? = nil, retain: Bool = true
    ) {
        self.ticker = ticker
        self.asOf = asOf
        self.facts = facts
        self.style = style
        self.includeFilings = includeFilings
        self.profile = profile
        self.retain = retain
    }

    private enum CodingKeys: String, CodingKey {
        case ticker, asOf, facts, style, includeFilings, profile, retain
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ticker = try c.decode(String.self, forKey: .ticker)
        asOf = try c.decode(Date.self, forKey: .asOf)
        facts = try c.decode([CallerFact].self, forKey: .facts)
        style = try c.decode(NarrateStyle.self, forKey: .style)
        includeFilings = try c.decode(Bool.self, forKey: .includeFilings)
        profile = try c.decodeIfPresent(String.self, forKey: .profile)
        retain = try c.decodeIfPresent(Bool.self, forKey: .retain) ?? true
    }
}

/// A caller-supplied fact. Becomes `Evidence(kind: .callerFact)`. Carries a value or a date.
public struct CallerFact: Codable, Sendable, Hashable {
    public var name: String
    public var value: Decimal?
    public var date: Date?
    public var unit: String?
    public var description: String

    public init(
        name: String, value: Decimal? = nil, date: Date? = nil, unit: String? = nil,
        description: String
    ) {
        self.name = name
        self.value = value
        self.date = date
        self.unit = unit
        self.description = description
    }
}

public enum NarrateStyle: String, Codable, Sendable, Hashable, CaseIterable {
    /// One sentence.
    case oneSentence
    /// At most three sentences.
    case short
}

public struct NarrateResponse: Codable, Sendable, Hashable {
    public var schemaVersion: String
    public var text: String
    /// Each cites `callerFact:<name>` or filing evidence.
    public var claims: [Claim]
    public var dropped: [DroppedClaim]
    /// Every cited item, including caller facts. Non-empty exactly when `claims` is non-empty.
    public var evidence: [Evidence]
    public var coverage: Coverage
    public var traceID: String?

    public init(
        schemaVersion: String = Receipts.schemaVersion, text: String, claims: [Claim] = [],
        dropped: [DroppedClaim] = [], evidence: [Evidence] = [], coverage: Coverage,
        traceID: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.text = text
        self.claims = claims
        self.dropped = dropped
        self.evidence = evidence
        self.coverage = coverage
        self.traceID = traceID
    }
}
