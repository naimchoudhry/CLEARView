import Foundation
import Testing
import ProjectFilesContract

/// Makes a folder from `entries`, scans it, and checks the listing against `expected` (the paths an Example writes).
func expectListing(
    _ entries: [String], contents: [String: String] = [:], lists expected: [String], clause: String,
    sourceLocation: SourceLocation = #_sourceLocation
) async throws {
    let sandbox = try Sandbox()
    defer { sandbox.cleanup() }
    try sandbox.makeOutside()
    try sandbox.make(entries, contents: contents)
    let tree = try await scanOK(sandbox.root, clause: clause, sourceLocation: sourceLocation)
    let actual = flatten(tree.items)
    #expect(actual == expected, "clause \(clause): expected \(expected), got \(actual)", sourceLocation: sourceLocation)
    let problems = structureProblems(tree)
    #expect(problems.isEmpty, "clause \(clause): inconsistent names, paths or URLs: \(problems)", sourceLocation: sourceLocation)
}

/// Runs `count` generated trees through the scanner; `check` returns problems for one case.
struct GeneratedCase {
    let index: Int
    let nodes: [ModelNode]
    let sandbox: Sandbox
    let tree: ProjectTree
    let expected: [Expected]
}

func forGeneratedTrees(seed: UInt64, count: Int = 120, odd: Bool = false, check: (GeneratedCase) -> [String]) async -> [String] {
    var generator = TreeGenerator(seed: seed, odd: odd)
    var failures: [String] = []
    for index in 0..<count {
        let nodes = generator.tree()
        do {
            let sandbox = try Sandbox(name: "Gen\(index)")
            defer { sandbox.cleanup() }
            try sandbox.build(nodes)
            let result = await scanResult(sandbox.root)
            guard let tree = result.success else {
                failures.append("case \(index): scan failed with \(result)")
                continue
            }
            let c = GeneratedCase(index: index, nodes: nodes, sandbox: sandbox, tree: tree, expected: ListingOracle.expected(nodes))
            failures += check(c).map { "case \(index): \($0)" }
        } catch {
            failures.append("case \(index): instrument fault, could not build the folder: \(error)")
        }
    }
    return failures
}
