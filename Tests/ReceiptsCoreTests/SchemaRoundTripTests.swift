import Foundation
import Testing
@testable import ReceiptsCore

/// One type's round trip: encode → validate against its schema → decode → compare.
struct RoundTripCase: Sendable, CustomTestStringConvertible {
    let name: String
    /// Schema file, optionally with a `#/$defs/...` pointer.
    let schema: String
    let run: @Sendable (SchemaRegistry, String) throws -> Void

    var testDescription: String { name }

    static func make<T: Codable & Equatable & Sendable>(
        _ name: String, _ schema: String, _ value: T
    ) -> RoundTripCase {
        RoundTripCase(name: name, schema: schema) { registry, ref in
            let data = try ReceiptsJSON.encoder().encode(value)
            let errors = registry.validate(try JSONValue.parse(data), against: ref)
            #expect(errors.isEmpty, "\(name): \(errors) in \(String(decoding: data, as: UTF8.self))")
            let decoded = try ReceiptsJSON.decoder().decode(T.self, from: data)
            #expect(decoded == value, "\(name) did not round-trip")
        }
    }
}

@Suite("Schema round trips")
struct SchemaRoundTripTests {
    static let ev = "evidence.schema.json"
    static let cov = "coverage.schema.json"
    static let brief = "brief.schema.json"
    static let trace = "trace.schema.json"

    static let populated: [RoundTripCase] = [
        .make("Interval", ev + "#/$defs/Interval", Samples.period),
        .make("TypedValue", ev + "#/$defs/TypedValue", Samples.typedValue),
        .make("SourceRef", ev + "#/$defs/SourceRef", Samples.sourceRef),
        .make("Evidence", ev, Samples.evidence),
        .make("SourceCheck", cov + "#/$defs/SourceCheck", Samples.sourceCheck),
        .make("CoverageGap", cov + "#/$defs/CoverageGap", Samples.gap),
        .make("Coverage", cov, Samples.coverage),
        .make("Query", "query.schema.json", Samples.query),
        .make("Assertion", brief + "#/$defs/Assertion", Samples.assertion),
        .make("CheckResult", brief + "#/$defs/CheckResult", Samples.check),
        .make("Claim", brief + "#/$defs/Claim", Samples.claim),
        .make("DroppedClaim", brief + "#/$defs/DroppedClaim", Samples.dropped),
        .make("Refusal", brief + "#/$defs/Refusal", Samples.refusal),
        .make("Brief", brief, Samples.brief),
        .make("BriefRequest", brief + "#/$defs/BriefRequest", Samples.briefRequest),
        .make("CatalystEvent", "catalyst-event.schema.json", Samples.catalyst),
        .make("MaterialEvent", "material-event.schema.json", Samples.material),
        .make("CatalystsRequest", "catalysts.schema.json#/$defs/CatalystsRequest", Samples.catalystsRequest),
        .make("CatalystsResponse", "catalysts.schema.json#/$defs/CatalystsResponse", Samples.catalystsResponse),
        .make("EventsRequest", "events.schema.json#/$defs/EventsRequest", Samples.eventsRequest),
        .make("EventsResponse", "events.schema.json#/$defs/EventsResponse", Samples.eventsResponse),
        .make("CallerFact", "narrate.schema.json#/$defs/CallerFact", Samples.callerFact),
        .make("NarrateRequest", "narrate.schema.json#/$defs/NarrateRequest", Samples.narrateRequest),
        .make("NarrateResponse", "narrate.schema.json#/$defs/NarrateResponse", Samples.narrateResponse),
        .make("ToolCallRecord", trace + "#/$defs/ToolCallRecord", Samples.toolCall),
        .make("TraceStep", trace + "#/$defs/TraceStep", Samples.step),
        .make("Totals", trace + "#/$defs/Totals", Samples.totals),
        .make("QuotaSnapshot", trace + "#/$defs/QuotaSnapshot", Samples.quota),
        .make("ModelRef", trace + "#/$defs/ModelRef", Samples.modelRef),
        .make("Provenance", trace + "#/$defs/Provenance", Samples.provenance),
        .make("Trace", trace, Samples.trace),
    ]

    static let minimal: [RoundTripCase] = [
        .make("Interval", ev + "#/$defs/Interval", Interval(start: Samples.asOf, end: Samples.asOf)),
        .make("TypedValue", ev + "#/$defs/TypedValue", TypedValue(name: "close")),
        .make("SourceRef", ev + "#/$defs/SourceRef", SourceRef(provider: "tool")),
        .make("Evidence", ev, Evidence(id: "e", kind: .computedStat, source: SourceRef(provider: "tool"))),
        .make("SourceCheck", cov + "#/$defs/SourceCheck", SourceCheck(source: "edgar.xbrl", itemsRetrieved: 0)),
        .make("CoverageGap", cov + "#/$defs/CoverageGap", CoverageGap(source: "prices", reason: .notSupported)),
        .make("Coverage", cov, Samples.coverageMinimal),
        .make("Query", "query.schema.json", Samples.queryMinimal),
        .make("Assertion", brief + "#/$defs/Assertion", Samples.assertionMinimal),
        .make("CheckResult", brief + "#/$defs/CheckResult", Samples.checkMinimal),
        .make("Refusal", brief + "#/$defs/Refusal", Refusal(category: "c", reason: "r")),
        .make("Brief", brief, Samples.briefMinimal),
        .make("BriefRequest", brief + "#/$defs/BriefRequest", Samples.briefRequestMinimal),
        .make("CatalystEvent", "catalyst-event.schema.json", Samples.catalystMinimal),
        .make("MaterialEvent", "material-event.schema.json", Samples.materialMinimal),
        .make("CatalystsRequest", "catalysts.schema.json#/$defs/CatalystsRequest", Samples.catalystsRequestMinimal),
        .make("CatalystsResponse", "catalysts.schema.json#/$defs/CatalystsResponse", Samples.catalystsResponseMinimal),
        .make("EventsRequest", "events.schema.json#/$defs/EventsRequest", Samples.eventsRequestMinimal),
        .make("EventsResponse", "events.schema.json#/$defs/EventsResponse", Samples.eventsResponseMinimal),
        .make("CallerFact", "narrate.schema.json#/$defs/CallerFact", Samples.callerFactMinimal),
        .make("NarrateRequest", "narrate.schema.json#/$defs/NarrateRequest", Samples.narrateRequestMinimal),
        .make("NarrateResponse", "narrate.schema.json#/$defs/NarrateResponse", Samples.narrateResponseMinimal),
        .make("ToolCallRecord", trace + "#/$defs/ToolCallRecord", Samples.toolCallMinimal),
        .make("TraceStep", trace + "#/$defs/TraceStep", Samples.stepMinimal),
        .make("Totals", trace + "#/$defs/Totals", Totals()),
        .make("QuotaSnapshot", trace + "#/$defs/QuotaSnapshot", Samples.quotaMinimal),
        .make("ModelRef", trace + "#/$defs/ModelRef", Samples.modelRefMinimal),
        .make("Provenance", trace + "#/$defs/Provenance", Samples.provenanceMinimal),
        .make("Trace", trace, Samples.traceMinimal),
    ]

    @Test("Populated values round-trip through their schema", arguments: populated)
    func populatedRoundTrip(_ c: RoundTripCase) throws {
        try c.run(RepoPaths.loadRegistry(), RepoPaths.schemaBase + c.schema)
    }

    @Test("Minimal values round-trip through their schema", arguments: minimal)
    func minimalRoundTrip(_ c: RoundTripCase) throws {
        try c.run(RepoPaths.loadRegistry(), RepoPaths.schemaBase + c.schema)
    }

    // MARK: Enums: Swift cases and schema enum lists are the same set

    struct EnumCase: Sendable, CustomTestStringConvertible {
        let name: String
        let schema: String
        let rawValues: [String]
        var testDescription: String { name }

        static func make<E: CaseIterable & RawRepresentable>(_ type: E.Type, _ schema: String) -> EnumCase
        where E.RawValue == String {
            EnumCase(name: "\(type)", schema: schema, rawValues: type.allCases.map(\.rawValue))
        }
    }

    static let enums: [EnumCase] = [
        .make(EvidenceKind.self, ev + "#/$defs/EvidenceKind"),
        .make(CoverageStatus.self, cov + "#/$defs/CoverageStatus"),
        .make(GapReason.self, cov + "#/$defs/GapReason"),
        .make(Intent.self, "query.schema.json#/$defs/Intent"),
        .make(BriefStatus.self, brief + "#/$defs/BriefStatus"),
        .make(ClaimKind.self, brief + "#/$defs/ClaimKind"),
        .make(CheckOutcome.self, brief + "#/$defs/CheckOutcome"),
        .make(SupportVerdict.self, brief + "#/$defs/SupportVerdict"),
        .make(DropReason.self, brief + "#/$defs/DropReason"),
        .make(ExplanationKind.self, brief + "#/$defs/ExplanationKind"),
        .make(EventType.self, "material-event.schema.json#/$defs/EventType"),
        .make(NarrateStyle.self, "narrate.schema.json#/$defs/NarrateStyle"),
    ]

    @Test("Enum cases match the schema exactly", arguments: enums)
    func enumMatchesSchema(_ e: EnumCase) throws {
        let parts = e.schema.split(separator: "#")
        let doc = try JSONValue.parse(Data(contentsOf: RepoPaths.schemas.appendingPathComponent(String(parts[0]))))
        let defName = String(parts[1].split(separator: "/").last!)
        let schemaValues = doc["$defs"]?[defName]?["enum"]?.arrayValue?.compactMap(\.stringValue) ?? []
        #expect(Set(schemaValues) == Set(e.rawValues))
        #expect(schemaValues.count == e.rawValues.count)
    }

    @Test("A catalyst event with neither date nor dateWindow is invalid")
    func catalystNeedsADate() throws {
        var event = Samples.catalystMinimal
        event.date = nil
        let data = try ReceiptsJSON.encoder().encode(event)
        let errors = try RepoPaths.loadRegistry()
            .validate(JSONValue.parse(data), against: RepoPaths.schemaBase + "catalyst-event.schema.json")
        #expect(errors.contains { $0.contains("anyOf") })
    }

    @Test("Absent retain decodes as true")
    func retainDefaultsToTrue() throws {
        let json = #"{ "ticker": "AAPL", "asOf": "2024-12-04T12:00:00.123Z" }"#
        let request = try ReceiptsJSON.decoder().decode(CatalystsRequest.self, from: Data(json.utf8))
        #expect(request.retain)
        let events = try ReceiptsJSON.decoder().decode(EventsRequest.self, from: Data(json.utf8))
        #expect(events.retain)
    }
}
