import Foundation

// schemas/brief.schema.json — agent-spec.md §5.3, §5.10, §8, §9.1, §10.3

public struct Brief: Codable, Sendable, Hashable {
    public var schemaVersion: String
    public var query: Query
    public var status: BriefStatus
    /// ID of a surviving claim; `nil` only if no claim survived.
    public var headlineClaimID: String?
    /// Only claims that passed the checker.
    public var claims: [Claim]
    /// Claims removed by the checker, with reason.
    public var dropped: [DroppedClaim]
    /// Everything cited by surviving claims. Non-empty exactly when `claims` is non-empty.
    public var evidence: [Evidence]
    /// Set for `.explainMove`.
    public var explanation: ExplanationKind?
    public var coverage: Coverage
    public var limitations: [String]
    /// Set when `status == .refused`.
    public var refusal: Refusal?
    /// `nil` when the request set `retain: false`.
    public var traceID: String?

    public init(
        schemaVersion: String = Receipts.schemaVersion, query: Query, status: BriefStatus,
        headlineClaimID: String? = nil, claims: [Claim] = [], dropped: [DroppedClaim] = [],
        evidence: [Evidence] = [], explanation: ExplanationKind? = nil, coverage: Coverage,
        limitations: [String] = [], refusal: Refusal? = nil, traceID: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.query = query
        self.status = status
        self.headlineClaimID = headlineClaimID
        self.claims = claims
        self.dropped = dropped
        self.evidence = evidence
        self.explanation = explanation
        self.coverage = coverage
        self.limitations = limitations
        self.refusal = refusal
        self.traceID = traceID
    }
}

/// Request envelope for the interactive capabilities: `Query` + `profile` + `retain`.
public struct BriefRequest: Codable, Sendable, Hashable {
    public var query: Query
    /// Model profile (agent-spec.md §6.2). `nil`: the caller's default.
    public var profile: String?
    /// Defaults to `true` when absent.
    public var retain: Bool

    public init(query: Query, profile: String? = nil, retain: Bool = true) {
        self.query = query
        self.profile = profile
        self.retain = retain
    }

    private enum CodingKeys: String, CodingKey { case query, profile, retain }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        query = try c.decode(Query.self, forKey: .query)
        profile = try c.decodeIfPresent(String.self, forKey: .profile)
        retain = try c.decodeIfPresent(Bool.self, forKey: .retain) ?? true
    }
}

public enum BriefStatus: String, Codable, Sendable, Hashable, CaseIterable {
    case answered, partial, insufficientEvidence, refused, failed
}

public struct Claim: Codable, Sendable, Hashable {
    public var id: String
    public var text: String
    public var kind: ClaimKind
    /// Required (non-empty) for `.numeric` and `.date`; enforced by the checker.
    public var assertions: [Assertion]
    /// At least one, all present in the response's `evidence`.
    public var evidenceIDs: [String]
    public var check: CheckResult

    public init(
        id: String, text: String, kind: ClaimKind, assertions: [Assertion] = [],
        evidenceIDs: [String], check: CheckResult
    ) {
        self.id = id
        self.text = text
        self.kind = kind
        self.assertions = assertions
        self.evidenceIDs = evidenceIDs
        self.check = check
    }
}

public enum ClaimKind: String, Codable, Sendable, Hashable, CaseIterable {
    case numeric, date, event, qualitative
}

/// One value a claim makes. The checker matches the whole set of fields, not just the value.
public struct Assertion: Codable, Sendable, Hashable {
    /// XBRL concept (e.g. `us-gaap:Revenues`) or tool value name.
    public var concept: String
    /// CIK, zero-padded to 10 digits.
    public var entity: String
    /// Reporting period or instant.
    public var period: Interval?
    /// e.g. `USD`, `shares`, `pct`, `date`.
    public var unit: String
    public var value: Decimal?
    public var date: Date?
    public var evidenceID: String

    public init(
        concept: String, entity: String, period: Interval? = nil, unit: String,
        value: Decimal? = nil, date: Date? = nil, evidenceID: String
    ) {
        self.concept = concept
        self.entity = entity
        self.period = period
        self.unit = unit
        self.value = value
        self.date = date
        self.evidenceID = evidenceID
    }
}

/// Which checker steps ran and their outcomes (agent-spec.md §8.1).
public struct CheckResult: Codable, Sendable, Hashable {
    public var structure: CheckOutcome
    public var assertions: CheckOutcome
    public var textConsistency: CheckOutcome
    public var temporal: CheckOutcome
    /// Model judge verdict; `nil` when the judge did not run.
    public var support: SupportVerdict?
    /// `nil` outside explain-move.
    public var causation: CheckOutcome?
    public var advice: CheckOutcome

    public init(
        structure: CheckOutcome, assertions: CheckOutcome, textConsistency: CheckOutcome,
        temporal: CheckOutcome, support: SupportVerdict? = nil, causation: CheckOutcome? = nil,
        advice: CheckOutcome
    ) {
        self.structure = structure
        self.assertions = assertions
        self.textConsistency = textConsistency
        self.temporal = temporal
        self.support = support
        self.causation = causation
        self.advice = advice
    }
}

public enum CheckOutcome: String, Codable, Sendable, Hashable, CaseIterable {
    case passed, failed, skipped
}

public enum SupportVerdict: String, Codable, Sendable, Hashable, CaseIterable {
    case supported, unsupported, unclear
}

public struct DroppedClaim: Codable, Sendable, Hashable {
    public var claim: Claim
    public var reason: DropReason
    public var detail: String?

    public init(claim: Claim, reason: DropReason, detail: String? = nil) {
        self.claim = claim
        self.reason = reason
        self.detail = detail
    }
}

/// Why the checker dropped a claim (agent-spec.md §8.1).
public enum DropReason: String, Codable, Sendable, Hashable, CaseIterable {
    case unknownEvidence, missingAssertion, assertionMismatch, unassertedValue
    case unsupported, unclear, causalOverreach, advice
}

/// agent-spec.md §10.3. Write `ExplanationKind.none` in full: a bare `.none` on an optional
/// means `Optional.none`.
public enum ExplanationKind: String, Codable, Sendable, Hashable, CaseIterable {
    /// A filing explicitly attributes the move or reports the triggering event.
    case documented
    /// A material event in the window plausibly contributed; not attributed by the source.
    case contributingEvent
    /// Filings exist in the window but none speaks to the move.
    case timingOnly
    /// No filing-based explanation found.
    case none
}

/// Set when a brief is refused (agent-spec.md §9.1).
public struct Refusal: Codable, Sendable, Hashable {
    /// Refusal category from the policy file.
    public var category: String
    public var reason: String
    /// Up to two factual alternatives.
    public var alternatives: [String]

    public init(category: String, reason: String, alternatives: [String] = []) {
        self.category = category
        self.reason = reason
        self.alternatives = alternatives
    }
}
