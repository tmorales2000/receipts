import Foundation

/// JSON coding for every schema type (docs/decisions/0008).
///
/// - Dates encode as RFC 3339 UTC with exactly three fractional digits
///   (`2024-11-20T21:05:12.123Z`). The decoder accepts only that form. Precision is whole
///   milliseconds: a date with finer precision is rounded to the nearest millisecond on encode.
/// - `Decimal` encodes as a JSON number.
/// - Optional properties that are `nil` are omitted, never written as `null`.
/// - Keys are sorted so output is stable.
public enum ReceiptsJSON {
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(Timestamp.format(date))
        }
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = Timestamp.parse(text) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Expected yyyy-MM-ddTHH:mm:ss.SSSZ, got \(text)"
                )
            }
            return date
        }
        return decoder
    }

    /// Millisecond-precision UTC timestamps. Built on integer milliseconds so that
    /// `parse(format(d)) == d` for any date constructed from whole milliseconds.
    public enum Timestamp {
        private static let calendar: Calendar = {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0)!
            return calendar
        }()

        /// Whole milliseconds since 1970-01-01T00:00:00Z, rounded to nearest.
        public static func milliseconds(_ date: Date) -> Int64 {
            Int64((date.timeIntervalSince1970 * 1000).rounded())
        }

        /// The date for a whole number of milliseconds since 1970.
        public static func date(milliseconds: Int64) -> Date {
            Date(timeIntervalSince1970: Double(milliseconds) / 1000)
        }

        public static func format(_ date: Date) -> String {
            let ms = milliseconds(date)
            let seconds = ms >= 0 ? ms / 1000 : (ms - 999) / 1000   // floor division
            let fraction = Int(ms - seconds * 1000)
            let c = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: Date(timeIntervalSince1970: Double(seconds))
            )
            return pad(c.year!, 4) + "-" + pad(c.month!, 2) + "-" + pad(c.day!, 2) + "T"
                + pad(c.hour!, 2) + ":" + pad(c.minute!, 2) + ":" + pad(c.second!, 2) + "."
                + pad(fraction, 3) + "Z"
        }

        public static func parse(_ text: String) -> Date? {
            // yyyy-MM-ddTHH:mm:ss.SSSZ: 24 ASCII characters.
            let b = Array(text.utf8)
            guard b.count == 24,
                  b[4] == UInt8(ascii: "-"), b[7] == UInt8(ascii: "-"), b[10] == UInt8(ascii: "T"),
                  b[13] == UInt8(ascii: ":"), b[16] == UInt8(ascii: ":"), b[19] == UInt8(ascii: "."),
                  b[23] == UInt8(ascii: "Z"),
                  let year = digits(b, 0, 4), let month = digits(b, 5, 2), let day = digits(b, 8, 2),
                  let hour = digits(b, 11, 2), let minute = digits(b, 14, 2),
                  let second = digits(b, 17, 2), let fraction = digits(b, 20, 3)
            else { return nil }
            let components = DateComponents(
                year: year, month: month, day: day, hour: hour, minute: minute, second: second
            )
            guard components.isValidDate(in: calendar),
                  let whole = calendar.date(from: components)
            else { return nil }
            let ms = Int64(whole.timeIntervalSince1970.rounded()) * 1000 + Int64(fraction)
            return date(milliseconds: ms)
        }

        private static func digits(_ bytes: [UInt8], _ start: Int, _ count: Int) -> Int? {
            var value = 0
            for byte in bytes[start..<(start + count)] {
                guard byte >= UInt8(ascii: "0"), byte <= UInt8(ascii: "9") else { return nil }
                value = value * 10 + Int(byte - UInt8(ascii: "0"))
            }
            return value
        }

        private static func pad(_ value: Int, _ width: Int) -> String {
            let s = String(value)
            return s.count >= width ? s : String(repeating: "0", count: width - s.count) + s
        }
    }
}
