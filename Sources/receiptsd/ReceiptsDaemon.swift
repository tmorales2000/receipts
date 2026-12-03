// receiptsd — local service exposing the agent over HTTP/SSE and MCP. Built in Phase 7.
// Binds 127.0.0.1:8742 by default, bearer-token auth. See docs/agent-spec.md §11.

import ArgumentParser
import ReceiptsCore

@main
struct ReceiptsDaemon: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "receiptsd",
        abstract: "Serve the Receipts agent over HTTP and MCP on this Mac.",
        version: Receipts.version
    )

    @Option(help: "Port to bind on 127.0.0.1.")
    var port: Int = 8742

    func run() throws {
        print("receiptsd \(Receipts.version) — not yet implemented (would bind 127.0.0.1:\(port))")
    }
}
