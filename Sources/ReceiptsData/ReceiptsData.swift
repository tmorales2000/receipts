// ReceiptsData — EDGAR, XBRL, ticker map, section splitter, price providers, cache, cassettes.
// See docs/agent-spec.md §4. Point-in-time (asOf) filtering lives here, below every tool.

import ReceiptsCore

public enum ReceiptsDataInfo {
    /// EDGAR requires ≤ 10 requests/second and a descriptive User-Agent with contact info.
    public static let edgarMaxRequestsPerSecond = 10
}
