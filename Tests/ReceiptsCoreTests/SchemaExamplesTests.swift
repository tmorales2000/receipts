import Foundation
import Testing
@testable import ReceiptsCore

/// Every file in `schemas/examples/` validates, decodes into its Swift type, and round-trips.
/// The mapping lives in `schemas/examples/manifest.json`, shared with scripts/validate-schemas.py.
@Suite("Schema examples")
struct SchemaExamplesTests {
    struct Entry: Sendable, CustomTestStringConvertible {
        let file: String
        let schema: String
        let type: String
        let response: Bool
        var testDescription: String { file }
    }

    static let manifestName = "manifest.json"

    static func manifest() throws -> [Entry] {
        let data = try Data(contentsOf: RepoPaths.examples.appendingPathComponent(manifestName))
        return try JSONValue.parse(data)["examples"]?.arrayValue?.map { e in
            Entry(
                file: e["file"]?.stringValue ?? "", schema: e["schema"]?.stringValue ?? "",
                type: e["type"]?.stringValue ?? "", response: e["response"] == .bool(true)
            )
        } ?? []
    }

    /// Type name → decode then re-encode with the Receipts coders.
    static let codecs: [String: @Sendable (Data) throws -> Data] = [
        "Query": roundTrip(Query.self),
        "Evidence": roundTrip(Evidence.self),
        "Coverage": roundTrip(Coverage.self),
        "CatalystEvent": roundTrip(CatalystEvent.self),
        "MaterialEvent": roundTrip(MaterialEvent.self),
        "Brief": roundTrip(Brief.self),
        "BriefRequest": roundTrip(BriefRequest.self),
        "CatalystsRequest": roundTrip(CatalystsRequest.self),
        "CatalystsResponse": roundTrip(CatalystsResponse.self),
        "EventsRequest": roundTrip(EventsRequest.self),
        "EventsResponse": roundTrip(EventsResponse.self),
        "NarrateRequest": roundTrip(NarrateRequest.self),
        "NarrateResponse": roundTrip(NarrateResponse.self),
        "Trace": roundTrip(Trace.self),
    ]

    static func roundTrip<T: Codable & Equatable & Sendable>(_ type: T.Type) -> @Sendable (Data) throws -> Data {
        { data in
            let value = try ReceiptsJSON.decoder().decode(T.self, from: data)
            let encoded = try ReceiptsJSON.encoder().encode(value)
            let again = try ReceiptsJSON.decoder().decode(T.self, from: encoded)
            guard again == value else { throw CocoaError(.coderInvalidValue) }
            return encoded
        }
    }

    // Swift Testing evaluates arguments eagerly; a missing manifest surfaces as zero cases,
    // which `manifestCoversEveryExample` then fails.
    static let entries: [Entry] = (try? manifest()) ?? []

    @Test("The manifest lists every example, and nothing else")
    func manifestCoversEveryExample() throws {
        let listed = Set(try Self.manifest().map(\.file))
        let files = try FileManager.default.contentsOfDirectory(atPath: RepoPaths.examples.path)
            .filter { $0.hasSuffix(".json") && $0 != Self.manifestName }
        #expect(!listed.isEmpty)
        #expect(Set(files) == listed, "unlisted: \(Set(files).subtracting(listed)); missing: \(listed.subtracting(files))")
        #expect(listed.count == (try Self.manifest()).count, "duplicate manifest entries")
    }

    @Test("Each example validates against its schema", arguments: entries)
    func validates(_ entry: Entry) throws {
        let instance = try JSONValue.parse(Data(contentsOf: RepoPaths.examples.appendingPathComponent(entry.file)))
        let errors = try RepoPaths.loadRegistry().validate(instance, against: RepoPaths.schemaBase + entry.schema)
        #expect(errors.isEmpty, "\(errors)")
    }

    @Test("Each example decodes into its Swift type and round-trips unchanged", arguments: entries)
    func roundTrips(_ entry: Entry) throws {
        let codec = try #require(Self.codecs[entry.type], "no codec for \(entry.type)")
        let data = try Data(contentsOf: RepoPaths.examples.appendingPathComponent(entry.file))
        let reencoded = try codec(data)
        #expect(try JSONValue.parse(reencoded) == JSONValue.parse(data))
        let errors = try RepoPaths.loadRegistry()
            .validate(JSONValue.parse(reencoded), against: RepoPaths.schemaBase + entry.schema)
        #expect(errors.isEmpty, "\(errors)")
    }

    @Test("Responses carry schemaVersion, coverage, and evidence; evidence is non-empty exactly when results are",
          arguments: entries.filter(\.response))
    func responseRules(_ entry: Entry) throws {
        let doc = try JSONValue.parse(Data(contentsOf: RepoPaths.examples.appendingPathComponent(entry.file)))
        #expect(doc["schemaVersion"] == .string(Receipts.schemaVersion))
        #expect(doc["schemaVersion"] == .string("0.1.0"))
        #expect(doc["coverage"]?.objectValue != nil)
        let evidence = try #require(doc["evidence"]?.arrayValue, "missing evidence")
        let results = (doc["claims"]?.arrayValue ?? []) + (doc["events"]?.arrayValue ?? [])
        #expect(evidence.isEmpty == results.isEmpty)
    }

    @Test("The response examples include a refusal and an empty result")
    func edgeCasesPresent() throws {
        let refused = try JSONValue.parse(Data(contentsOf: RepoPaths.examples.appendingPathComponent("brief-refused.json")))
        #expect(refused["status"] == .string("refused"))
        #expect(refused["refusal"]?.objectValue != nil)
        #expect(refused["claims"] == .array([]) && refused["evidence"] == .array([]))

        let empty = try JSONValue.parse(Data(contentsOf: RepoPaths.examples.appendingPathComponent("events-response-empty.json")))
        #expect(empty["events"] == .array([]) && empty["evidence"] == .array([]))
        #expect(empty["coverage"]?["status"] == .string("complete"))
    }
}
