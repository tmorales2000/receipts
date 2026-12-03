import Testing
@testable import ReceiptsModels

@Suite("Model profiles")
struct ProfileTests {
    @Test("Default profile is local (ADR 0007)")
    func defaultIsLocal() {
        #expect(Profile.defaultProfile == .local)
    }

    @Test("Raw values match agent-spec §6.2 profile names")
    func rawValues() {
        #expect(Profile.allCases.map(\.rawValue) == ["local", "interactive", "interactive-offline", "batch-local"])
    }
}
