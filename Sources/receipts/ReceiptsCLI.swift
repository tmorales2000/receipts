// receipts — developer and scripting CLI. Subcommands arrive in Phase 5:
//   receipts brief | catalysts | events | narrate | trace
// See docs/agent-spec.md §14.

import ArgumentParser
import ReceiptsCore

@main
struct ReceiptsCLI: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "receipts",
        abstract: "Research a US stock from SEC filings and price data, with receipts.",
        version: Receipts.version
    )

    func run() throws {
        print("receipts \(Receipts.version) (schema \(Receipts.schemaVersion)) — not yet implemented")
    }
}
