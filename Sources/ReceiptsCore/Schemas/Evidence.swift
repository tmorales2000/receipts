import Foundation

// schemas/evidence.schema.json — agent-spec.md §5.2

/// A closed time interval, encoded as `{start, end}`. Used wherever the spec writes
/// `DateInterval` (Foundation's own coding is `{start, duration}`).
public struct Interval: Codable, Sendable, Hashable {
    public var start: Date
    public var end: Date

    public init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }

    public init(_ interval: DateInterval) {
        self.init(start: interval.start, end: interval.end)
    }

    /// `nil` when `end` precedes `start`.
    public var dateInterval: DateInterval? {
        end >= start ? DateInterval(start: start, end: end) : nil
    }
}

public struct Evidence: Codable, Sendable, Hashable, Identifiable {
    /// Stable, e.g. `edgar:<accession>#item2.02:p3`.
    public var id: String
    public var kind: EvidenceKind
    public var source: SourceRef
    /// Acceptance time, fact filed date, or bar close.
    public var publishedAt: Date?
    /// Text evidence: the exact span, at most 1,200 characters.
    public var excerpt: String?
    public var values: [TypedValue]

    public init(
        id: String, kind: EvidenceKind, source: SourceRef, publishedAt: Date? = nil,
        excerpt: String? = nil, values: [TypedValue] = []
    ) {
        self.id = id
        self.kind = kind
        self.source = source
        self.publishedAt = publishedAt
        self.excerpt = excerpt
        self.values = values
    }
}

public enum EvidenceKind: String, Codable, Sendable, Hashable, CaseIterable {
    case filingMetadata, filingText, xbrlFact, priceBars, computedStat, callerFact
}

public struct SourceRef: Codable, Sendable, Hashable {
    /// e.g. `edgar`, `caller`, `tool`.
    public var provider: String
    public var url: String?
    /// SEC accession number, `##########-##-######`.
    public var accession: String?
    public var parameters: [String: String]?

    public init(
        provider: String, url: String? = nil, accession: String? = nil,
        parameters: [String: String]? = nil
    ) {
        self.provider = provider
        self.url = url
        self.accession = accession
        self.parameters = parameters
    }
}

public struct TypedValue: Codable, Sendable, Hashable {
    /// e.g. `Revenues`, `close`, `pct_change_1d`, `event_date`.
    public var name: String
    public var value: Decimal?
    public var date: Date?
    /// e.g. `USD`, `shares`, `pct`, `USD/share`.
    public var unit: String?
    public var period: Interval?

    public init(
        name: String, value: Decimal? = nil, date: Date? = nil, unit: String? = nil,
        period: Interval? = nil
    ) {
        self.name = name
        self.value = value
        self.date = date
        self.unit = unit
        self.period = period
    }
}
