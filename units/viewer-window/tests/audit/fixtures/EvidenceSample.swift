import Foundation
import EvidenceContract

/// Synthetic evidence for the Evidence section's tests, as in the clauses' Examples: the specs `a` and `b`, the test
/// file `units/u/tests/audit/a/ATests.swift`, which uses the oracle `units/u/tests/audit/oracles/AOracle.swift`.
nonisolated enum EvidenceSample {
    static let testFile = "units/u/tests/audit/a/ATests.swift"
    static let otherTestFile = "units/u/tests/audit/a/BTests.swift"
    static let oracleFile = "units/u/tests/audit/oracles/AOracle.swift"

    /// A disabled test with a function, a comment and a need.
    static let t1 = EvidenceTest(name: "a#1.1: one by hand", file: testFile, line: 12, function: "aOneByHand",
                                 needs: ["app"], isDisabled: true, comment: "A hand check")
    static let t2 = EvidenceTest(name: "a#1.1: two", file: testFile, line: 30, function: "aTwo", needs: [],
                                 isDisabled: false, comment: nil)
    /// A test with no function.
    static let t3 = EvidenceTest(name: "a#1.1: three", file: otherTestFile, line: 5, function: nil, needs: [],
                                 isDisabled: false, comment: nil)

    static let clause11 = EvidenceClause(id: "1.1", statement: "THE Viewer SHALL show a thing.", tests: [t1, t2, t3],
                                         result: EvidenceResult(outcome: .pass, notes: "all pass"))
    static let specA = EvidenceSpec(name: "a", requirementsPath: "specs/a/requirements.md", tier: 2, units: ["u"],
                                    clauses: [clause11], report: EvidenceReport(verdict: "PASS", writtenAt: "2026-12-08T11:17:38Z"),
                                    evidenceFingerprint: "f1", gate2: .none)
    static let specB = EvidenceSpec(name: "b", requirementsPath: "specs/b/requirements.md", tier: 3, units: ["u"],
                                    clauses: [EvidenceClause(id: "2.1", statement: "Two one.", tests: [], result: nil),
                                              EvidenceClause(id: "2.2", statement: "Two two.", tests: [], result: nil)],
                                    report: nil, evidenceFingerprint: "f2", gate2: .notApplicable)
    static let index = EvidenceIndex(specs: [specA, specB], records: .read)

    /// A CLEAR project's listed files: README.md is the first, `clear/rules.md` makes it a CLEAR project (5.9).
    static let files = ["README.md", "clear/rules.md", "specs/a/requirements.md", "specs/b/requirements.md"]

    static func file(_ path: String = testFile, text: String = "import Testing\n", uses: [String]? = nil) -> EvidenceFile {
        EvidenceFile(path: path, text: text, uses: uses ?? (path == testFile ? [oracleFile] : []))
    }

    /// A reader that gives `index`, and the test file with its oracle.
    static func reader(index: EvidenceIndex = EvidenceSample.index) -> FakeEvidence {
        let reader = FakeEvidence(index: index)
        reader.setFile(testFile, .success(file()))
        reader.setFile(oracleFile, .success(file(oracleFile, text: "enum AOracle {}\n", uses: [])))
        return reader
    }

    // MARK: Generated input

    static func randomWord(_ rng: inout SplitMix64, letters: String = "abcdefghijklmnopqrstuvwxyz") -> String {
        let alphabet = Array(letters)
        return String((0..<Int.random(in: 1...8, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
    }

    static func randomApproval(_ rng: inout SplitMix64) -> EvidenceApproval {
        let ticket = ["CV-", "T-", "PROC-"].randomElement(using: &rng)! + String(Int.random(in: 1...99, using: &rng))
        let by = ["Sam", "Ada Lovelace", "naim", "O'Brien", "José"].randomElement(using: &rng)!
        let day = String(format: "%04d-%02d-%02d", Int.random(in: 2020...2030, using: &rng), Int.random(in: 1...12, using: &rng),
                         Int.random(in: 1...28, using: &rng))
        let time = String(format: "T%02d:%02d:%02dZ", Int.random(in: 0...23, using: &rng), Int.random(in: 0...59, using: &rng),
                          Int.random(in: 0...59, using: &rng))
        return EvidenceApproval(ticket: ticket, by: by, at: day + time, evidenceFingerprint: randomWord(&rng))
    }

    static func randomTest(_ rng: inout SplitMix64, needs: Set<String>? = nil, disabled: Bool? = nil) -> EvidenceTest {
        let pool = ["app", "display", "network", "z", "b", "build"]
        let chosen = needs ?? Set(pool.filter { _ in Bool.random(using: &rng) })
        return EvidenceTest(name: "t \(randomWord(&rng))", file: "units/u/tests/audit/s/\(randomWord(&rng)).swift",
                            line: Int.random(in: 1...400, using: &rng),
                            function: Bool.random(using: &rng) ? randomWord(&rng) : nil, needs: chosen,
                            isDisabled: disabled ?? Bool.random(using: &rng), comment: Bool.random(using: &rng) ? "c" : nil)
    }

    static func randomIndex(_ rng: inout SplitMix64) -> EvidenceIndex {
        let specs: [EvidenceSpec] = (0..<Int.random(in: 0...5, using: &rng)).map { n in
            let name = "spec\(n)" + randomWord(&rng)
            let clauses: [EvidenceClause] = (0..<Int.random(in: 0...5, using: &rng)).map { k in
                EvidenceClause(id: "\(n + 1).\(k + 1)", statement: randomWord(&rng),
                               tests: (0..<Int.random(in: 0...3, using: &rng)).map { _ in randomTest(&rng) },
                               result: Bool.random(using: &rng) ? EvidenceResult(outcome: .pass, notes: "") : nil)
            }
            let gates: [EvidenceGate2] = [.notApplicable, .none, .current(randomApproval(&rng)), .lapsed(randomApproval(&rng))]
            return EvidenceSpec(name: name, requirementsPath: "specs/\(name)/requirements.md", tier: Int.random(in: 1...3, using: &rng),
                                units: ["u"], clauses: clauses, report: nil, evidenceFingerprint: randomWord(&rng),
                                gate2: gates.randomElement(using: &rng)!)
        }
        return EvidenceIndex(specs: specs, records: .read)
    }
}
