// ReceiptsModels — model providers, routing profiles, context budgets.
// See docs/agent-spec.md §6 (providers, profiles) and §7 (context budgets).
// FoundationModels and MLX imports arrive in Phase 4.

import ReceiptsCore

/// Model routing profiles (agent-spec.md §6.2).
public enum Profile: String, CaseIterable, Sendable {
    /// On-device + MLX. Default for the CLI and testbench; needs no entitlement (ADR 0007).
    case local
    /// Signed app: PCC when available, falling back to local per step.
    case interactive
    case interactiveOffline = "interactive-offline"
    /// receiptsd bulk calls; local-only.
    case batchLocal = "batch-local"

    /// Default for the CLI and testbench.
    public static let defaultProfile: Profile = .local
}
