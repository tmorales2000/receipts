// ReceiptsBench — testbench runner. See docs/testbench-spec.md.
// Always runs in replay mode against Bench/Cassettes; a cache miss is a failure.

import ArgumentParser
import ReceiptsCore

@main
struct ReceiptsBench: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ReceiptsBench",
        abstract: "Measure retrieval, grounding, refusals, and cost on recorded data.",
        version: Receipts.version
    )

    @Option(help: "Model profile to evaluate.")
    var profile: String = "interactive"

    @Option(help: "Comma-separated dataset names (e.g. retrieval,grounding,refusal).")
    var sets: String = "retrieval"

    func run() throws {
        print("ReceiptsBench \(Receipts.version) — not yet implemented (profile: \(profile), sets: \(sets))")
    }
}
