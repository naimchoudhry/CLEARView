import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 3.1: the evidence fingerprint.
@Suite("evidence#3.1")
struct FingerprintTests {
    static let example: [String: String] = [
        "units/u/tests/audit/a/ATests.swift": "import Testing\n",
        "units/u/tests/audit/oracles/AOracle.swift": "struct AOracle {}\n",
        "units/u/tests/audit/fixtures/notes.md": "# Notes\n",
    ]
    static let noise: [String: String] = [
        "units/u/tests/audit/b/BTests.swift": "import Testing\nstruct B {}\n",
        "units/u/tests/audit/a/.DS_Store": "junk",
        "units/u/tests/unit/UTests.swift": "import Testing\nstruct U {}\n",
    ]

    func examplePlusNoise() -> Project {
        let p = Project()
        p.spec("a", units: "[u]", body: ["- [1.1] THE A SHALL be."])
        for (path, text) in Self.example.merging(Self.noise, uniquingKeysWith: { $1 }) { p.write(path, text) }
        return p
    }

    func fingerprint(_ p: Project, _ spec: String = "a") async throws -> String {
        try #require(try await indexOf(p).spec(spec)).evidenceFingerprint
    }

    // clear-clause: evidence#3.1
    @Test("evidence#3.1: example: the fingerprint of spec a is f255d488f6eb")
    func exampleFingerprint() async throws {
        // The oracle is measured against the known value first.
        let reference = FingerprintOracle.fingerprint(spec: "a", units: ["u"], files: Self.example.mapValues { Data($0.utf8) })
        guard reference == "f255d488f6eb" else {
            Issue.record("instrument fault: the oracle gave \(reference) for the clause's example, not f255d488f6eb")
            return
        }
        let got = try await fingerprint(examplePlusNoise())
        #expect(got == "f255d488f6eb", "clause 3.1: expected f255d488f6eb, got \(got)")
    }

    // clear-clause: evidence#3.1
    @Test("evidence#3.1: example: one byte of AOracle.swift changes it; BTests.swift, UTests.swift or .DS_Store do not")
    func exampleChanges() async throws {
        let p = examplePlusNoise()
        p.write("units/u/tests/audit/oracles/AOracle.swift", "struct BOracle {}\n")
        let changed = try await fingerprint(p)
        #expect(changed != "f255d488f6eb" && changed != "empty", "clause 3.1: expected another fingerprint after a one-byte change of AOracle.swift, got \(changed)")
        #expect(changed.count == 12 && changed.allSatisfy { $0.isHexDigit && !$0.isUppercase }, "clause 3.1: expected 12 lowercase hexadecimal digits, got \(changed)")
        let q = examplePlusNoise()
        q.write("units/u/tests/audit/b/BTests.swift", "import Testing\nstruct Different {}\n")
        q.write("units/u/tests/unit/UTests.swift", "struct Other {}\n")
        q.write("units/u/tests/audit/a/.DS_Store", "other junk")
        let same = try await fingerprint(q)
        #expect(same == "f255d488f6eb", "clause 3.1: expected f255d488f6eb after changing BTests.swift, UTests.swift and .DS_Store, got \(same)")
    }

    // clear-clause: evidence#3.1
    @Test("evidence#3.1: example: a spec whose units have no tests/audit folder has the fingerprint empty")
    func exampleEmpty() async throws {
        let p = Project()
        p.spec("a", units: "[u, v]", body: ["- [1.1] THE A SHALL be."])
        p.write("units/u/src/X.swift", "struct X {}\n")
        p.write("units/v/tests/unit/VTests.swift", "struct V {}\n")
        let got = try await fingerprint(p)
        #expect(got == "empty", "clause 3.1: expected empty, got \(got)")
        // Only other specs' folders, noise and a .build folder: still nothing.
        p.write("units/u/tests/audit/other/OTests.swift", "struct O {}\n")
        p.write("units/u/tests/audit/oracles/.DS_Store", "junk")
        p.write("units/u/tests/audit/fixtures/.build/x.o", "junk")
        p.write("units/v/tests/audit/oracles/xcuserdata/me.xcuserdatad/y", "junk")
        let still = try await fingerprint(p)
        #expect(still == "empty", "clause 3.1: expected empty with only other specs' folders, .DS_Store, .build and xcuserdata files, got \(still)")
    }

    // clear-clause: evidence#3.1
    @Test("evidence#3.1: leaves out other specs' folders, .DS_Store, .build and xcuserdata, and keeps every file of the spec, oracles and fixtures")
    func exclusions() async throws {
        let p = examplePlusNoise()
        let base = try await fingerprint(p)
        for path in ["units/u/tests/audit/oracles/.DS_Store", "units/u/tests/audit/fixtures/sub/.DS_Store", "units/u/tests/audit/a/.build/x", "units/u/tests/audit/fixtures/.build/y/z",
                     "units/u/tests/audit/oracles/xcuserdata/u.xcuserdatad/s", "units/u/tests/audit/a/sub/xcuserdata/q", "units/u/tests/audit/c/CTests.swift",
                     "units/w/tests/audit/a/WTests.swift"] {
            p.write(path, "ignored \(path)")
            let now = try await fingerprint(p)
            #expect(now == base, "clause 3.1: expected \(path) to be left out, but the fingerprint changed from \(base) to \(now)")
        }
        for path in ["units/u/tests/audit/a/sub/deeper/New.swift", "units/u/tests/audit/oracles/New.swift", "units/u/tests/audit/fixtures/data/new.json", "units/u/tests/audit/fixtures/.hidden"] {
            let before = try await fingerprint(p)
            p.write(path, "counted \(path)")
            let now = try await fingerprint(p)
            #expect(now != before, "clause 3.1: expected \(path) to count, but the fingerprint stayed \(before)")
        }
    }

    // clear-clause: evidence#3.1
    @Test("evidence#3.1: files of every unit of the spec count, in one sorted list by path bytes")
    func severalUnits() async throws {
        let files: [String: String] = [
            "units/u/tests/audit/a/B.swift": "one", "units/u/tests/audit/a/a.swift": "two", "units/v/tests/audit/a/A.swift": "three",
            "units/u/tests/audit/a-b/x.swift": "ignored folder", "units/u/tests/audit/oracles/Z.swift": "four",
            "units/u/tests/audit/a/é.swift": "five",
        ]
        let p = Project()
        p.spec("a", units: "[v, u]", body: ["- [1.1] THE A SHALL be."])
        for (path, text) in files { p.write(path, text) }
        // Names as the file system stores them (it may store é decomposed), as clear/bin/clear reads them.
        let want = FingerprintOracle.fingerprint(spec: "a", units: ["u", "v"], files: p.filesOnDisk())
        let got = try await fingerprint(p)
        #expect(got == want, "clause 3.1: expected \(want) (paths ordered by UTF-8 bytes across units), got \(got)")
    }

    // clear-clause: evidence#3.1
    @Test("evidence#3.1: property: generated trees give the fingerprint the oracle computes")
    func propertyFingerprints() async throws {
        var rng = seededGenerator(31)
        let seed = rng.seed
        let p = Project()
        struct Case { let spec: String; let units: [String]; let files: [String: Data] }
        var cases: [Case] = []
        let pieces = ["Alpha", "beta", "a-b", "a.b", "a_b", "b", "Zed", "é", "ü", "10", "2", "x y"]
        for n in 0..<110 {
            let spec = String(format: "f%03d", n)
            let units = (0..<rng.int(1...2)).map { "fu\(n)x\($0)" }
            p.spec(spec, units: "[\(units.joined(separator: ", "))]", body: ["- [1.1] THE F SHALL be."])
            var files: [String: Data] = [:]
            for _ in 0..<rng.int(0...8) {
                let unit = rng.chance(10) ? "other\(n)" : rng.pick(units)
                var parts: [String] = [rng.pick([spec, spec, "oracles", "fixtures", "elsewhere", ".build", "xcuserdata"])]
                for _ in 0..<rng.int(0...2) { parts.append(rng.pick(pieces + [".build", "xcuserdata"])) }
                parts.append(rng.chance(10) ? ".DS_Store" : rng.pick(pieces) + ".txt")
                let path = "units/\(unit)/tests/audit/" + parts.joined(separator: "/")
                files[path] = Data(rng.bytes(rng.pick([0, 1, 5, 40])))
            }
            // Every second spec has a file that counts, so that at least 55 fingerprints aren't "empty" whatever the seed.
            if n % 2 == 0 { files["units/\(units[0])/tests/audit/\(spec)/Forced.txt"] = Data([1]) }
            // A path can't be both a file and a folder: drop files that are a prefix folder of another.
            let all = files.keys
            for path in all where all.contains(where: { $0.hasPrefix(path + "/") }) { files[path] = nil }
            for (path, data) in files { p.write(path, data: data) }
            cases.append(Case(spec: spec, units: units, files: files))
        }
        let index = try await indexOf(p)
        let onDisk = p.filesOnDisk()
        var nonEmpty = 0
        for c in cases {
            let want = FingerprintOracle.fingerprint(spec: c.spec, units: c.units, files: onDisk)
            if want != "empty" { nonEmpty += 1 }
            let got = index.spec(c.spec)?.evidenceFingerprint
            #expect(got == want, "clause 3.1 (seed \(seed)): \(c.spec) expected \(want) over \(c.files.keys.sorted()), got \(String(describing: got))")
        }
        #expect(nonEmpty > 50, "instrument fault (seed \(seed)): only \(nonEmpty) generated specs had evidence files")
    }
}

/// Requirement 3.2: whether the Gate 2 approval is current.
@Suite("evidence#3.2")
struct CurrencyTests {
    /// 3.1's first Example, with a Gate 2 approval recording its fingerprint on the branch.
    func project(evidence: String = "f255d488f6eb", tier: Int = 2) throws -> Project {
        let p = Project()
        p.spec("a", tier: tier, units: "[u]", body: ["- [1.1] THE A SHALL be."])
        for (path, text) in FingerprintTests.example.merging(FingerprintTests.noise, uniquingKeysWith: { $1 }) { p.write(path, text) }
        p.write("specs/a/findings/CV-1.md", "# Findings\n")
        try p.initGit()
        let at = "2026-12-08T10:00:00Z"
        try p.commitRecords([Records.approvalPath(spec: "a", ticket: "CV-1", at: at): Records.approval(spec: "a", ticket: "CV-1", at: at, evidence: evidence)])
        return p
    }

    let approval = EvidenceApproval(ticket: "CV-1", by: "@someone", at: "2026-12-08T10:00:00Z", evidenceFingerprint: "f255d488f6eb")

    func gate(_ p: Project) async throws -> EvidenceGate2 { try #require(try await indexOf(p).spec("a")).gate2 }

    // clear-clause: evidence#3.2
    @Test("evidence#3.2: example: an approval recording f255d488f6eb is current, and lapsed after one byte of ATests.swift changes")
    func exampleCurrentThenLapsed() async throws {
        let p = try project()
        let now = try await gate(p)
        #expect(now == .current(approval), "clause 3.2: expected .current(\(approval)), got \(now)")
        p.write("units/u/tests/audit/a/ATests.swift", "import Testinh\n")
        let later = try await gate(p)
        #expect(later == .lapsed(approval), "clause 3.2: expected .lapsed(\(approval)) after one byte of ATests.swift changed, got \(later)")
    }

    // clear-clause: evidence#3.2
    @Test("evidence#3.2: example: a change to specs/a/findings/CV-1.md leaves the approval current")
    func exampleFindings() async throws {
        let p = try project()
        p.write("specs/a/findings/CV-1.md", "# Findings\n\nChanged.\n")
        let now = try await gate(p)
        #expect(now == .current(approval), "clause 3.2: expected .current after findings changed (outside the fingerprint), got \(now)")
    }

    // clear-clause: evidence#3.2
    @Test("evidence#3.2: any later edit to the evidence lapses it: a changed, added or removed file; not an edit outside it")
    func anyEditLapses() async throws {
        let edits: [(String, (Project) -> Void)] = [
            ("changing an oracle", { $0.write("units/u/tests/audit/oracles/AOracle.swift", "struct AOracle { }\n") }),
            ("changing a fixture", { $0.write("units/u/tests/audit/fixtures/notes.md", "# Notes!\n") }),
            ("adding a test file", { $0.write("units/u/tests/audit/a/New.swift", "\n") }),
            ("adding a fixture", { $0.write("units/u/tests/audit/fixtures/more.md", "x\n") }),
            ("removing a test file", { $0.remove("units/u/tests/audit/a/ATests.swift") }),
            ("removing a fixture", { $0.remove("units/u/tests/audit/fixtures/notes.md") }),
        ]
        for (label, edit) in edits {
            let p = try project()
            edit(p)
            let now = try await gate(p)
            #expect(now == .lapsed(approval), "clause 3.2: expected .lapsed after \(label), got \(now)")
        }
        let outside: [(String, (Project) -> Void)] = [
            ("changing another spec's tests", { $0.write("units/u/tests/audit/b/BTests.swift", "changed\n") }),
            ("changing the builder's tests", { $0.write("units/u/tests/unit/UTests.swift", "changed\n") }),
            ("a new .DS_Store", { $0.write("units/u/tests/audit/oracles/.DS_Store", "x") }),
            ("changing the requirements", { $0.write("specs/a/notes.md", "x\n") }),
        ]
        for (label, edit) in outside {
            let p = try project()
            edit(p)
            let now = try await gate(p)
            #expect(now == .current(approval), "clause 3.2: expected .current after \(label), got \(now)")
        }
    }

    // clear-clause: evidence#3.2
    @Test("evidence#3.2: an approval recording another fingerprint has lapsed")
    func otherFingerprint() async throws {
        let p = try project(evidence: "000000000000")
        let now = try await gate(p)
        let recorded = EvidenceApproval(ticket: "CV-1", by: "@someone", at: "2026-12-08T10:00:00Z", evidenceFingerprint: "000000000000")
        #expect(now == .lapsed(recorded), "clause 3.2: expected .lapsed(\(recorded)) for a recorded fingerprint that isn't the spec's, got \(now)")
    }
}
