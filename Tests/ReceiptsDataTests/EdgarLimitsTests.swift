import Testing
@testable import ReceiptsData

@Suite("EDGAR client limits")
struct EdgarLimitsTests {
    @Test("Rate limit stays within SEC fair-access guidance")
    func rateLimitWithinGuidance() {
        #expect(ReceiptsDataInfo.edgarMaxRequestsPerSecond <= 10)
    }
}
