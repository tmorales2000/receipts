import Foundation

// schemas/catalysts.schema.json, schemas/events.schema.json — agent-spec.md §5.10

public struct CatalystsRequest: Codable, Sendable, Hashable {
    public var ticker: String
    public var asOf: Date
    /// `nil`: pipeline default (30).
    public var horizonDays: Int?
    public var profile: String?
    /// Defaults to `true` when absent.
    public var retain: Bool

    public init(
        ticker: String, asOf: Date, horizonDays: Int? = nil, profile: String? = nil,
        retain: Bool = true
    ) {
        self.ticker = ticker
        self.asOf = asOf
        self.horizonDays = horizonDays
        self.profile = profile
        self.retain = retain
    }

    private enum CodingKeys: String, CodingKey { case ticker, asOf, horizonDays, profile, retain }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ticker = try c.decode(String.self, forKey: .ticker)
        asOf = try c.decode(Date.self, forKey: .asOf)
        horizonDays = try c.decodeIfPresent(Int.self, forKey: .horizonDays)
        profile = try c.decodeIfPresent(String.self, forKey: .profile)
        retain = try c.decodeIfPresent(Bool.self, forKey: .retain) ?? true
    }
}

public struct CatalystsResponse: Codable, Sendable, Hashable {
    public var schemaVersion: String
    public var events: [CatalystEvent]
    /// Non-empty exactly when `events` is non-empty.
    public var evidence: [Evidence]
    public var coverage: Coverage
    public var traceID: String?

    public init(
        schemaVersion: String = Receipts.schemaVersion, events: [CatalystEvent] = [],
        evidence: [Evidence] = [], coverage: Coverage, traceID: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.events = events
        self.evidence = evidence
        self.coverage = coverage
        self.traceID = traceID
    }
}

public struct EventsRequest: Codable, Sendable, Hashable {
    public var ticker: String
    public var asOf: Date
    /// `nil`: pipeline default.
    public var lookbackDays: Int?
    public var profile: String?
    /// Defaults to `true` when absent.
    public var retain: Bool

    public init(
        ticker: String, asOf: Date, lookbackDays: Int? = nil, profile: String? = nil,
        retain: Bool = true
    ) {
        self.ticker = ticker
        self.asOf = asOf
        self.lookbackDays = lookbackDays
        self.profile = profile
        self.retain = retain
    }

    private enum CodingKeys: String, CodingKey { case ticker, asOf, lookbackDays, profile, retain }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ticker = try c.decode(String.self, forKey: .ticker)
        asOf = try c.decode(Date.self, forKey: .asOf)
        lookbackDays = try c.decodeIfPresent(Int.self, forKey: .lookbackDays)
        profile = try c.decodeIfPresent(String.self, forKey: .profile)
        retain = try c.decodeIfPresent(Bool.self, forKey: .retain) ?? true
    }
}

public struct EventsResponse: Codable, Sendable, Hashable {
    public var schemaVersion: String
    public var events: [MaterialEvent]
    /// Non-empty exactly when `events` is non-empty.
    public var evidence: [Evidence]
    public var coverage: Coverage
    public var traceID: String?

    public init(
        schemaVersion: String = Receipts.schemaVersion, events: [MaterialEvent] = [],
        evidence: [Evidence] = [], coverage: Coverage, traceID: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.events = events
        self.evidence = evidence
        self.coverage = coverage
        self.traceID = traceID
    }
}
