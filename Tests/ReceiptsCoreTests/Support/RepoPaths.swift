import Foundation

/// Repository paths for tests, found from this file's location (no resource bundle).
enum RepoPaths {
    /// `<repo>/Tests/ReceiptsCoreTests/Support/RepoPaths.swift` → `<repo>`.
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    static let schemas = root.appendingPathComponent("schemas")
    static let examples = schemas.appendingPathComponent("examples")

    /// Base for every schema `$id`. An identifier only; never fetched.
    static let schemaBase = "https://github.com/tmorales2000/receipts/schemas/"

    static func loadRegistry() throws -> SchemaRegistry {
        try SchemaRegistry.load(directory: schemas)
    }
}
