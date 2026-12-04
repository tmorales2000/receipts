import Foundation

/// A small JSON Schema (draft 2020-12) validator for this repository's schemas only
/// (docs/decisions/0008).
///
/// It implements a fixed subset of keywords. Loading a schema that uses any other keyword, or a
/// `format` other than `date-time`, throws `SchemaError.unsupportedKeyword` /
/// `.unsupportedFormat`, so a schema can never rely on a keyword this validator would silently
/// ignore. `$ref`s are resolved only among the loaded documents; nothing is fetched.
struct SchemaRegistry: Sendable {
    static let supportedKeywords: Set<String> = [
        "$schema", "$id", "$ref", "$defs", "$comment", "title", "description", "default",
        "examples", "type", "properties", "required", "additionalProperties", "items", "enum",
        "const", "minimum", "maximum", "exclusiveMinimum", "minLength", "maxLength", "pattern",
        "format", "minItems", "maxItems", "oneOf", "anyOf",
    ]
    static let supportedFormats: Set<String> = ["date-time"]
    static let draft = "https://json-schema.org/draft/2020-12/schema"

    enum SchemaError: Error, Equatable {
        case missingID(String)
        case duplicateID(String)
        case wrongDraft(String)
        case unsupportedKeyword(keyword: String, at: String)
        case unsupportedFormat(format: String, at: String)
        case nestedID(at: String)
        case invalidSchema(String)
        case unresolvedRef(ref: String, at: String)
    }

    /// Absolute `$id` (no fragment) → document.
    private(set) var documents: [String: JSONValue] = [:]

    /// Loads every `*.schema.json` in `directory`.
    static func load(directory: URL) throws -> SchemaRegistry {
        let files = try FileManager.default
            .contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasSuffix(".schema.json") }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        return try SchemaRegistry(documents: files.map { try JSONValue.parse(Data(contentsOf: $0)) })
    }

    /// Loads the given schema documents, checking keywords and `$ref`s.
    init(documents docs: [JSONValue]) throws {
        for doc in docs {
            guard let id = doc["$id"]?.stringValue, id.contains("://") else {
                throw SchemaError.missingID(String(describing: doc["title"]))
            }
            guard doc["$schema"]?.stringValue == Self.draft else { throw SchemaError.wrongDraft(id) }
            guard documents[id] == nil else { throw SchemaError.duplicateID(id) }
            documents[id] = doc
        }
        for (id, doc) in documents {
            try checkKeywords(doc, base: id, path: id + "#", isRoot: true)
        }
    }

    /// Validates `instance` against an absolute schema reference such as
    /// `https://…/brief.schema.json` or `https://…/catalysts.schema.json#/$defs/CatalystsRequest`.
    /// Returns error messages; empty means valid.
    func validate(_ instance: JSONValue, against ref: String) -> [String] {
        guard let (schema, base) = resolve(ref, base: ref) else { return ["unresolved \(ref)"] }
        var errors: [String] = []
        validate(instance, schema: schema, base: base, path: "$", errors: &errors)
        return errors
    }

    // MARK: Loading

    private func checkKeywords(_ schema: JSONValue, base: String, path: String, isRoot: Bool) throws {
        if case .bool = schema { return }
        guard let object = schema.objectValue else { throw SchemaError.invalidSchema(path) }
        for (key, value) in object.sorted(by: { $0.key < $1.key }) {
            guard Self.supportedKeywords.contains(key) else {
                throw SchemaError.unsupportedKeyword(keyword: key, at: path)
            }
            switch key {
            case "$id" where !isRoot:
                throw SchemaError.nestedID(at: path)
            case "$schema" where !isRoot:
                throw SchemaError.unsupportedKeyword(keyword: key, at: path)
            case "format":
                guard let f = value.stringValue, Self.supportedFormats.contains(f) else {
                    throw SchemaError.unsupportedFormat(format: "\(value)", at: path)
                }
            case "$ref":
                guard let ref = value.stringValue, resolve(ref, base: base) != nil else {
                    throw SchemaError.unresolvedRef(ref: "\(value)", at: path)
                }
            case "properties", "$defs":
                guard let children = value.objectValue else { throw SchemaError.invalidSchema(path + "/" + key) }
                for (name, child) in children {
                    try checkKeywords(child, base: base, path: path + "/\(key)/\(name)", isRoot: false)
                }
            case "items", "additionalProperties":
                try checkKeywords(value, base: base, path: path + "/" + key, isRoot: false)
            case "oneOf", "anyOf":
                guard let children = value.arrayValue, !children.isEmpty else {
                    throw SchemaError.invalidSchema(path + "/" + key)
                }
                for (i, child) in children.enumerated() {
                    try checkKeywords(child, base: base, path: path + "/\(key)/\(i)", isRoot: false)
                }
            case "pattern":
                guard let p = value.stringValue, (try? NSRegularExpression(pattern: p)) != nil else {
                    throw SchemaError.invalidSchema(path + "/pattern")
                }
            default:
                break
            }
        }
    }

    // MARK: References

    /// Resolves `ref` relative to `base`, returning the subschema and its document's base URI.
    private func resolve(_ ref: String, base: String) -> (JSONValue, String)? {
        let parts = ref.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
        let target = String(parts[0])
        let pointer = parts.count > 1 ? String(parts[1]) : ""
        let baseDoc = String(base.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0])

        let docURI: String
        if target.isEmpty {
            docURI = baseDoc
        } else if target.contains("://") {
            docURI = target
        } else if let slash = baseDoc.lastIndex(of: "/") {
            docURI = String(baseDoc[...slash]) + target
        } else {
            return nil
        }
        guard var node = documents[docURI] else { return nil }
        if !pointer.isEmpty {
            guard pointer.hasPrefix("/") else { return nil }
            for raw in pointer.dropFirst().split(separator: "/", omittingEmptySubsequences: false) {
                let token = raw.replacingOccurrences(of: "~1", with: "/")
                    .replacingOccurrences(of: "~0", with: "~")
                guard let next = node[token] else { return nil }
                node = next
            }
        }
        return (node, docURI)
    }

    // MARK: Validation

    private func validate(
        _ instance: JSONValue, schema: JSONValue, base: String, path: String, errors: inout [String]
    ) {
        if case .bool(let allowed) = schema {
            if !allowed { errors.append("\(path): not allowed") }
            return
        }
        guard let s = schema.objectValue else { return }

        if let ref = s["$ref"]?.stringValue {
            if let (target, targetBase) = resolve(ref, base: base) {
                validate(instance, schema: target, base: targetBase, path: path, errors: &errors)
            } else {
                errors.append("\(path): unresolved $ref \(ref)")
            }
        }

        if let type = s["type"] {
            let allowed = type.arrayValue?.compactMap(\.stringValue) ?? [type.stringValue ?? ""]
            if !allowed.contains(where: { Self.matches(instance, type: $0) }) {
                errors.append("\(path): expected \(allowed.joined(separator: "|")), got \(instance.typeName)")
                return
            }
        }
        if let options = s["enum"]?.arrayValue, !options.contains(instance) {
            errors.append("\(path): \(instance) not in enum")
        }
        if let constant = s["const"], constant != instance {
            errors.append("\(path): \(instance) != const \(constant)")
        }

        switch instance {
        case .number(let n):
            if case .number(let min)? = s["minimum"], n < min { errors.append("\(path): \(n) < minimum \(min)") }
            if case .number(let max)? = s["maximum"], n > max { errors.append("\(path): \(n) > maximum \(max)") }
            if case .number(let min)? = s["exclusiveMinimum"], n <= min {
                errors.append("\(path): \(n) <= exclusiveMinimum \(min)")
            }
        case .string(let str):
            let length = Double(str.unicodeScalars.count)
            if case .number(let min)? = s["minLength"], length < min { errors.append("\(path): shorter than \(min)") }
            if case .number(let max)? = s["maxLength"], length > max { errors.append("\(path): longer than \(max)") }
            if let pattern = s["pattern"]?.stringValue,
               let regex = try? NSRegularExpression(pattern: pattern),
               regex.firstMatch(in: str, range: NSRange(str.startIndex..., in: str)) == nil {
                errors.append("\(path): \"\(str)\" does not match \(pattern)")
            }
            if s["format"]?.stringValue == "date-time", !Self.isDateTime(str) {
                errors.append("\(path): \"\(str)\" is not an RFC 3339 date-time")
            }
        case .array(let items):
            let count = Double(items.count)
            if case .number(let min)? = s["minItems"], count < min { errors.append("\(path): fewer than \(min) items") }
            if case .number(let max)? = s["maxItems"], count > max { errors.append("\(path): more than \(max) items") }
            if let itemSchema = s["items"] {
                for (i, item) in items.enumerated() {
                    validate(item, schema: itemSchema, base: base, path: "\(path)[\(i)]", errors: &errors)
                }
            }
        case .object(let object):
            for key in s["required"]?.arrayValue?.compactMap(\.stringValue) ?? [] where object[key] == nil {
                errors.append("\(path): missing required \"\(key)\"")
            }
            let properties = s["properties"]?.objectValue ?? [:]
            for (key, value) in object {
                if let propertySchema = properties[key] {
                    validate(value, schema: propertySchema, base: base, path: "\(path).\(key)", errors: &errors)
                } else if let additional = s["additionalProperties"] {
                    if case .bool(false) = additional {
                        errors.append("\(path): unexpected property \"\(key)\"")
                    } else {
                        validate(value, schema: additional, base: base, path: "\(path).\(key)", errors: &errors)
                    }
                }
            }
        case .null, .bool:
            break
        }

        if let anyOf = s["anyOf"]?.arrayValue {
            let passing = anyOf.filter { passes(instance, schema: $0, base: base) }
            if passing.isEmpty { errors.append("\(path): matches none of anyOf") }
        }
        if let oneOf = s["oneOf"]?.arrayValue {
            let passing = oneOf.filter { passes(instance, schema: $0, base: base) }.count
            if passing != 1 { errors.append("\(path): matches \(passing) of oneOf, expected 1") }
        }
    }

    private func passes(_ instance: JSONValue, schema: JSONValue, base: String) -> Bool {
        var errors: [String] = []
        validate(instance, schema: schema, base: base, path: "$", errors: &errors)
        return errors.isEmpty
    }

    private static func matches(_ value: JSONValue, type: String) -> Bool {
        switch (type, value) {
        case ("null", .null), ("boolean", .bool), ("number", .number), ("string", .string),
             ("array", .array), ("object", .object):
            true
        case ("integer", .number(let n)):
            n.rounded() == n
        default:
            false
        }
    }

    /// RFC 3339 `date-time`, with calendar validation.
    static func isDateTime(_ s: String) -> Bool {
        let pattern = #"^(\d{4})-(\d{2})-(\d{2})[Tt](\d{2}):(\d{2}):(\d{2})(\.\d+)?([Zz]|[+-]\d{2}:\d{2})$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: s, range: NSRange(s.startIndex..., in: s))
        else { return false }
        func int(_ i: Int) -> Int { Int((s as NSString).substring(with: m.range(at: i)))! }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let c = DateComponents(year: int(1), month: int(2), day: int(3), hour: int(4), minute: int(5), second: min(int(6), 59))
        return int(6) <= 60 && c.isValidDate(in: calendar)
    }
}
