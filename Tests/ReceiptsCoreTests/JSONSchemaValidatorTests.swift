import Foundation
import Testing

/// Tests for the vendored validator itself (docs/decisions/0008).
@Suite("JSON Schema validator")
struct JSONSchemaValidatorTests {
    static let base = "https://example.test/schemas/"

    private func schema(_ id: String, _ body: String) throws -> JSONValue {
        let json = """
        { "$schema": "https://json-schema.org/draft/2020-12/schema", "$id": "\(Self.base)\(id)", \(body) }
        """
        return try JSONValue.parse(Data(json.utf8))
    }

    private func json(_ text: String) throws -> JSONValue {
        try JSONValue.parse(Data(text.utf8))
    }

    // MARK: Unsupported keywords fail at load time

    @Test(
        "A schema using an unimplemented keyword fails to load",
        arguments: [
            (#""unevaluatedProperties": false"#, "unevaluatedProperties"),
            (#""if": { "required": ["a"] }, "then": { "required": ["b"] }"#, "if"),
            (#""properties": { "a": { "not": { "type": "string" } } }"#, "not"),
            (#""$defs": { "X": { "type": "array", "uniqueItems": true } }"#, "uniqueItems"),
            (#""allOf": [ { "type": "object" } ]"#, "allOf"),
            (#""patternProperties": { "^x": { "type": "string" } }"#, "patternProperties"),
        ]
    )
    func unsupportedKeywordFails(body: String, keyword: String) throws {
        let doc = try schema("bad.schema.json", body)
        #expect {
            _ = try SchemaRegistry(documents: [doc])
        } throws: { error in
            guard case SchemaRegistry.SchemaError.unsupportedKeyword(let found, _) = error else { return false }
            return found == keyword
        }
    }

    @Test("A format other than date-time fails to load")
    func unsupportedFormatFails() throws {
        let doc = try schema("bad.schema.json", #""type": "string", "format": "uri""#)
        #expect(throws: SchemaRegistry.SchemaError.self) { _ = try SchemaRegistry(documents: [doc]) }
    }

    @Test("An unresolvable $ref fails to load")
    func badRefFails() throws {
        let local = try schema("a.schema.json", ##""$ref": "#/$defs/Missing""##)
        #expect(throws: SchemaRegistry.SchemaError.self) { _ = try SchemaRegistry(documents: [local]) }
        let remote = try schema("b.schema.json", #""$ref": "other.schema.json""#)
        #expect(throws: SchemaRegistry.SchemaError.self) { _ = try SchemaRegistry(documents: [remote]) }
    }

    @Test("A nested $id fails to load")
    func nestedIDFails() throws {
        let doc = try schema("a.schema.json", #""$defs": { "X": { "$id": "x", "type": "string" } }"#)
        #expect(throws: SchemaRegistry.SchemaError.self) { _ = try SchemaRegistry(documents: [doc]) }
    }

    @Test("The repository's schemas all load")
    func repositorySchemasLoad() throws {
        let registry = try RepoPaths.loadRegistry()
        #expect(registry.documents.count == 10)
    }

    // MARK: Each keyword rejects what it should

    private func registry() throws -> SchemaRegistry {
        let main = try schema("main.schema.json", """
        "type": "object",
        "additionalProperties": false,
        "required": ["name", "kind"],
        "properties": {
          "name": { "type": "string", "minLength": 2, "maxLength": 5, "pattern": "^[a-z]+$" },
          "kind": { "$ref": "#/$defs/Kind" },
          "when": { "type": "string", "format": "date-time" },
          "count": { "type": "integer", "minimum": 0, "maximum": 10 },
          "ratio": { "type": "number", "exclusiveMinimum": 0 },
          "tags": { "type": "array", "minItems": 1, "maxItems": 2, "items": { "type": "string" } },
          "fixed": { "const": "x" },
          "map": { "type": "object", "additionalProperties": { "type": "string" } },
          "other": { "$ref": "other.schema.json#/$defs/Flag" },
          "either": { "anyOf": [ { "type": "string" }, { "type": "integer" } ] },
          "exactly": { "oneOf": [ { "type": "number" }, { "type": "integer" } ] }
        },
        "$defs": { "Kind": { "type": "string", "enum": ["a", "b"] } }
        """)
        let other = try schema("other.schema.json", #""$defs": { "Flag": { "type": "boolean" } }"#)
        return try SchemaRegistry(documents: [main, other])
    }

    @Test("A valid instance passes")
    func validPasses() throws {
        let instance = try json("""
        { "name": "abc", "kind": "a", "when": "2024-11-20T21:05:12.123Z", "count": 3, "ratio": 0.5,
          "tags": ["x"], "fixed": "x", "map": { "k": "v" }, "other": true, "either": 2, "exactly": 1.5 }
        """)
        #expect(try registry().validate(instance, against: Self.base + "main.schema.json") == [])
    }

    @Test(
        "Invalid instances fail",
        arguments: [
            (#"{ "kind": "a" }"#, "missing required"),
            (#"{ "name": "abc", "kind": "a", "extra": 1 }"#, "unexpected property"),
            (#"{ "name": 12, "kind": "a" }"#, "expected string"),
            (#"{ "name": "abc", "kind": "c" }"#, "not in enum"),
            (#"{ "name": "a", "kind": "a" }"#, "shorter than"),
            (#"{ "name": "abcdef", "kind": "a" }"#, "longer than"),
            (#"{ "name": "AB", "kind": "a" }"#, "does not match"),
            (#"{ "name": "abc", "kind": "a", "when": "2024-11-20" }"#, "date-time"),
            (#"{ "name": "abc", "kind": "a", "when": "2024-02-30T00:00:00Z" }"#, "date-time"),
            (#"{ "name": "abc", "kind": "a", "count": 1.5 }"#, "expected integer"),
            (#"{ "name": "abc", "kind": "a", "count": -1 }"#, "minimum"),
            (#"{ "name": "abc", "kind": "a", "count": 11 }"#, "maximum"),
            (#"{ "name": "abc", "kind": "a", "ratio": 0 }"#, "exclusiveMinimum"),
            (#"{ "name": "abc", "kind": "a", "tags": [] }"#, "fewer than"),
            (#"{ "name": "abc", "kind": "a", "tags": ["a", "b", "c"] }"#, "more than"),
            (#"{ "name": "abc", "kind": "a", "tags": [1] }"#, "expected string"),
            (#"{ "name": "abc", "kind": "a", "fixed": "y" }"#, "const"),
            (#"{ "name": "abc", "kind": "a", "map": { "k": 1 } }"#, "expected string"),
            (#"{ "name": "abc", "kind": "a", "other": 1 }"#, "expected boolean"),
            (#"{ "name": "abc", "kind": "a", "either": true }"#, "anyOf"),
            (#"{ "name": "abc", "kind": "a", "exactly": 2 }"#, "oneOf"),
            (#"[]"#, "expected object"),
        ]
    )
    func invalidFails(instance: String, expected: String) throws {
        let errors = try registry().validate(json(instance), against: Self.base + "main.schema.json")
        #expect(errors.contains { $0.contains(expected) }, "errors: \(errors)")
    }

    @Test("Booleans and numbers stay distinct")
    func booleansAreNotNumbers() throws {
        #expect(try json("true") == .bool(true))
        #expect(try json("1") == .number(1))
    }
}
