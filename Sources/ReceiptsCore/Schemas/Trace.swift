import Foundation

// schemas/trace.schema.json — agent-spec.md §5.8, §12

public struct Trace: Codable, Sendable, Hashable {
    public var schemaVersion: String
    public var id: String
    public var query: Query
    /// Model profile used (agent-spec.md §6.2).
    public var profile: String
    public var steps: [TraceStep]
    public var totals: Totals
    /// PCC quota status when available.
    public var quota: QuotaSnapshot?
    public var provenance: Provenance
    public var coverage: Coverage
    public var outcome: BriefStatus

    public init(
        schemaVersion: String = Receipts.schemaVersion, id: String, query: Query,
        profile: String, steps: [TraceStep] = [], totals: Totals, quota: QuotaSnapshot? = nil,
        provenance: Provenance, coverage: Coverage, outcome: BriefStatus
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.query = query
        self.profile = profile
        self.steps = steps
        self.totals = totals
        self.quota = quota
        self.provenance = provenance
        self.coverage = coverage
        self.outcome = outcome
    }
}

public struct TraceStep: Codable, Sendable, Hashable {
    /// e.g. `parse`, `gather.filings`, `select`, `synthesize`, `check`.
    public var name: String
    /// Provider + model ID; `nil` for tool-only steps.
    public var model: String?
    public var budgetTokens: Int?
    public var inputTokens: Int?
    public var outputTokens: Int?
    /// `true` when token counts were estimated rather than reported by the provider.
    public var estimatedTokens: Bool?
    public var toolCalls: [ToolCallRecord]
    public var evidenceAdded: [String]
    public var startedAt: Date
    public var durationMs: Int
    public var error: String?

    public init(
        name: String, model: String? = nil, budgetTokens: Int? = nil, inputTokens: Int? = nil,
        outputTokens: Int? = nil, estimatedTokens: Bool? = nil, toolCalls: [ToolCallRecord] = [],
        evidenceAdded: [String] = [], startedAt: Date, durationMs: Int, error: String? = nil
    ) {
        self.name = name
        self.model = model
        self.budgetTokens = budgetTokens
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.estimatedTokens = estimatedTokens
        self.toolCalls = toolCalls
        self.evidenceAdded = evidenceAdded
        self.startedAt = startedAt
        self.durationMs = durationMs
        self.error = error
    }
}

public struct ToolCallRecord: Codable, Sendable, Hashable {
    public var tool: String
    public var arguments: [String: String]
    public var evidenceIDs: [String]
    public var durationMs: Int
    public var error: String?

    public init(
        tool: String, arguments: [String: String] = [:], evidenceIDs: [String] = [],
        durationMs: Int, error: String? = nil
    ) {
        self.tool = tool
        self.arguments = arguments
        self.evidenceIDs = evidenceIDs
        self.durationMs = durationMs
        self.error = error
    }
}

public struct Totals: Codable, Sendable, Hashable {
    public var inputTokens: Int
    public var outputTokens: Int
    public var modelCalls: Int
    public var pccRequests: Int
    public var toolCalls: Int
    public var latencyMs: Int

    public init(
        inputTokens: Int = 0, outputTokens: Int = 0, modelCalls: Int = 0, pccRequests: Int = 0,
        toolCalls: Int = 0, latencyMs: Int = 0
    ) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.modelCalls = modelCalls
        self.pccRequests = pccRequests
        self.toolCalls = toolCalls
        self.latencyMs = latencyMs
    }
}

public struct QuotaSnapshot: Codable, Sendable, Hashable {
    public var available: Bool
    public var reason: String?
    public var remaining: Int?

    public init(available: Bool, reason: String? = nil, remaining: Int? = nil) {
        self.available = available
        self.reason = reason
        self.remaining = remaining
    }
}

/// What produced a result: models, OS build, prompt templates, settings, and data hashes.
public struct Provenance: Codable, Sendable, Hashable {
    public var models: [ModelRef]
    public var osBuild: String
    /// Template name to hash.
    public var promptTemplateHashes: [String: String]
    public var inferenceSettings: [String: String]
    /// Source URL or cache key to response hash.
    public var dataResponseHashes: [String: String]
    /// `true` for results produced with the PCC entitlement (agent-spec.md §6.5).
    public var requiresEntitlement: Bool

    public init(
        models: [ModelRef] = [], osBuild: String, promptTemplateHashes: [String: String] = [:],
        inferenceSettings: [String: String] = [:], dataResponseHashes: [String: String] = [:],
        requiresEntitlement: Bool = false
    ) {
        self.models = models
        self.osBuild = osBuild
        self.promptTemplateHashes = promptTemplateHashes
        self.inferenceSettings = inferenceSettings
        self.dataResponseHashes = dataResponseHashes
        self.requiresEntitlement = requiresEntitlement
    }
}

public struct ModelRef: Codable, Sendable, Hashable {
    public var provider: String
    public var id: String
    public var version: String?

    public init(provider: String, id: String, version: String? = nil) {
        self.provider = provider
        self.id = id
        self.version = version
    }
}
