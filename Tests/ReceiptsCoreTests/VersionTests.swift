import Testing
@testable import ReceiptsCore

@Suite("Package basics")
struct VersionTests {
    @Test("Schema version is semver")
    func schemaVersionIsSemver() {
        let parts = Receipts.schemaVersion.split(separator: ".")
        #expect(parts.count == 3)
        #expect(parts.allSatisfy { Int($0) != nil })
    }
}
