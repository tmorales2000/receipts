// ReceiptsCore — schemas, orchestrator, pipelines, claim checker, refusal policy, tracing.
// See docs/agent-spec.md §5 (schemas), §8 (checker), §9 (refusals), §10 (pipelines).

public enum Receipts {
    /// Package version. Bumped at release (agent-spec.md §11.5).
    public static let version = "0.0.1"

    /// Schema version carried by every top-level response. Semver; see agent-spec.md §5.
    public static let schemaVersion = "0.1.0"
}
