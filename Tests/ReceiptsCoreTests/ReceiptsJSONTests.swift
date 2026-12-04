import Foundation
import Testing
@testable import ReceiptsCore

@Suite("JSON encoding")
struct ReceiptsJSONTests {
    private struct Box<T: Codable & Equatable>: Codable, Equatable { var v: T }

    @Test("A whole-millisecond date round-trips exactly")
    func wholeMillisecondDateRoundTrips() throws {
        let date = Date(timeIntervalSince1970: 1_733_313_600.123)
        let data = try ReceiptsJSON.encoder().encode(Box(v: date))
        #expect(String(decoding: data, as: UTF8.self) == #"{"v":"2024-12-04T12:00:00.123Z"}"#)
        let decoded = try ReceiptsJSON.decoder().decode(Box<Date>.self, from: data)
        #expect(decoded.v == date)
    }

    @Test(
        "Whole-millisecond dates across a wide range round-trip exactly",
        arguments: [Int64(0), 1, 999, 1_000, -1, -1_001, 946_684_799_999, 1_733_313_600_123, 4_102_444_800_000]
    )
    func millisecondsRoundTrip(ms: Int64) throws {
        let date = ReceiptsJSON.Timestamp.date(milliseconds: ms)
        let text = ReceiptsJSON.Timestamp.format(date)
        #expect(ReceiptsJSON.Timestamp.parse(text) == date, "\(ms) → \(text)")
    }

    @Test(
        "The decoder accepts only yyyy-MM-ddTHH:mm:ss.SSSZ",
        arguments: [
            "2024-12-04T12:00:00Z", "2024-12-04T12:00:00.12Z", "2024-12-04T12:00:00.1234Z",
            "2024-12-04T12:00:00.123+00:00", "2024-12-04 12:00:00.123Z", "2024-02-30T12:00:00.000Z",
            "2024-12-04T24:00:00.000Z",
        ]
    )
    func rejectsOtherForms(text: String) {
        #expect(ReceiptsJSON.Timestamp.parse(text) == nil)
    }

    @Test("Decimal encodes as a JSON number and keeps its digits")
    func decimalIsANumber() throws {
        let value = Decimal(string: "12345678901234.56")!
        let data = try ReceiptsJSON.encoder().encode(Box(v: value))
        #expect(String(decoding: data, as: UTF8.self) == #"{"v":12345678901234.56}"#)
        #expect(try ReceiptsJSON.decoder().decode(Box<Decimal>.self, from: data).v == value)
    }

    @Test("Nil optionals are omitted, not null")
    func nilOmitted() throws {
        let data = try ReceiptsJSON.encoder().encode(TypedValue(name: "close"))
        #expect(String(decoding: data, as: UTF8.self) == #"{"name":"close"}"#)
    }
}
