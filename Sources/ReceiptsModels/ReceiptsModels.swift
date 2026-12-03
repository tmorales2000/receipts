// ReceiptsModels — model providers, routing profiles, context budgets.
// See docs/agent-spec.md §6 (providers, profiles) and §7 (context budgets).
// FoundationModels and MLX imports arrive in Phase 4.

import ReceiptsCore

public enum Profile: String, CaseIterable, Sendable {
    case interactive
    case interactiveOffline = "interactive-offline"
    case batchLocal = "batch-local"
}
