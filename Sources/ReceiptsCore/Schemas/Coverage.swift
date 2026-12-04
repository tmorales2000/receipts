import Foundation

// schemas/coverage.schema.json — agent-spec.md §5.9

/// What was checked and what could not be. Never `complete` when any source or item was missed.
public struct Coverage: Codable, Sendable, Hashable {
    public var status: CoverageStatus
    /// The period the request asked about.
    public var window: Interval?
    public var sourcesChecked: [SourceCheck]
    public var gaps: [CoverageGap]

    public init(
        status: CoverageStatus, window: Interval? = nil, sourcesChecked: [SourceCheck] = [],
        gaps: [CoverageGap] = []
    ) {
        self.status = status
        self.window = window
        self.sourcesChecked = sourcesChecked
        self.gaps = gaps
    }
}

public enum CoverageStatus: String, Codable, Sendable, Hashable, CaseIterable {
    case complete, partial, unavailable
}

public struct SourceCheck: Codable, Sendable, Hashable {
    /// e.g. `edgar.submissions`, `edgar.filing`, `edgar.xbrl`, `prices`.
    public var source: String
    public var itemsExpected: Int?
    public var itemsRetrieved: Int

    public init(source: String, itemsExpected: Int? = nil, itemsRetrieved: Int) {
        self.source = source
        self.itemsExpected = itemsExpected
        self.itemsRetrieved = itemsRetrieved
    }
}

public struct CoverageGap: Codable, Sendable, Hashable {
    public var source: String
    public var reason: GapReason
    /// e.g. the accession that failed.
    public var detail: String?

    public init(source: String, reason: GapReason, detail: String? = nil) {
        self.source = source
        self.reason = reason
        self.detail = detail
    }
}

public enum GapReason: String, Codable, Sendable, Hashable, CaseIterable {
    case upstreamUnavailable, fetchFailed, budgetExhausted, parseFailed, notSupported
}
