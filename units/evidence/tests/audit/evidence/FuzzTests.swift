import Foundation
import Testing
import EvidenceContract
import Evidence

/// Input from outside: files, documents and git's own files. Random input never crashes the reader nor breaks a clause.
@Suite("evidence#fuzz")
struct FuzzTests {
    static let requirementsFragments = [
        "- [1.1] THE X SHALL be.", "- [2.3a] THE X SHALL be.", "  wrapped text", "    - [9.9] hidden", "  - Example: x", "", "---", "tier: 2", "tier: abc",
        "units: [", "units:", "units: [a, , b]", "- [", "- []", "- [1.1", "- [1.1]", "- [..] x", "- [1.1] SUPERSEDED", "- [1.1] MOVED to", "\t- [3.1] tab",
        "### Requirement", "- [1.1] — ünï ✓", "\u{0}", "- [99999999999999999999.1] big", "\u{FEFF}- [1.2] bom",
    ]

    func checkInvariants(_ index: EvidenceIndex, seed: UInt64, _ what: String) {
        let names = index.specs.map(\.name)
        #expect(names == names.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }, "clauses 1.1 (seed \(seed)): \(what): expected the specs in name order, got \(names)")
        for spec in index.specs {
            for clause in spec.clauses {
                #expect(ClauseOracle.isID(clause.id), "clause 1.1 (seed \(seed)): \(what): expected clause IDs of two or more numbers, got \(clause.id) in \(spec.name)")
                #expect(!clause.statement.contains("\n"), "clause 1.1 (seed \(seed)): \(what): expected a statement on one line, got \(clause.statement.debugDescription)")
                #expect(!ClauseOracle.isTombstone(clause.statement), "clause 1.1 (seed \(seed)): \(what): expected no tombstone, got \(clause.id) \(clause.statement)")
                for test in clause.tests {
                    #expect(test.file.hasPrefix("units/") && test.file.contains("/tests/audit/") && test.file.hasSuffix(".swift"), "clause 1.2 (seed \(seed)): \(what): expected an audit Swift file, got \(test.file)")
                    #expect(test.line >= 1, "clause 1.3 (seed \(seed)): \(what): expected a line from 1, got \(test.line)")
                }
            }
        }
    }

    // clear-clause: evidence#1.1
    @Test("evidence#1.1: fuzz: random requirements files never crash the index or break the clause rules")
    func fuzzRequirements() async throws {
        var rng = seededGenerator(101)
        let seed = rng.seed
        let p = Project()
        for n in 0..<60 {
            var lines: [String] = []
            for _ in 0..<rng.int(0...25) { lines.append(rng.pick(Self.requirementsFragments)) }
            var data = Data(lines.joined(separator: rng.pick(["\n", "\r\n", "\n\n"])).utf8)
            if rng.chance(30) { data.append(contentsOf: rng.bytes(rng.int(1...64))) }
            if rng.chance(10) { data = Data(rng.bytes(rng.int(0...200))) }
            if rng.chance(10) { data = Data() }
            p.write("specs/\(rng.pick(["", "deep/", "policies/"]))f\(String(format: "%03d", n))/requirements.md", data: data)
        }
        let index = try await indexOf(p)
        checkInvariants(index, seed: seed, "random requirements")
    }

    // clear-clause: evidence#1.2, evidence#1.3
    @Test("evidence#1.2: fuzz: random Swift files never crash the index or break the tag rules")
    func fuzzSwiftFiles() async throws {
        var rng = seededGenerator(102)
        let seed = rng.seed
        let fragments = [
            "// \(Tag.clause) fz#1.1", "// \(Tag.clause)", "// \(Tag.clause) fz#1.1, fz#1.2, #, a#, #1.1", "\(Tag.test)name\")", "\(Tag.test)unterminated", "\(Tag.test)ends with slash \\",
            "@Test(\"", "@Test(", "func ", "func", "func f() {}", ".disabled(", "// \(Tag.needs)", "// \(Tag.needs) ,,, app,", "/// doc", "//", "///", "// MARK:", "",
            "ünï ✓ \u{0}", "\\", "\"", String(repeating: "x", count: 500),
        ]
        let p = Project()
        p.spec("fz", units: "[u]", body: ["- [1.1] THE FZ SHALL one.", "- [1.2] THE FZ SHALL two."])
        for n in 0..<80 {
            var data = Data((0..<rng.int(0...40)).map { _ in rng.pick(fragments) }.joined(separator: rng.pick(["\n", "\n", "\r\n"])).utf8)
            if rng.chance(20) { data.append(contentsOf: rng.bytes(rng.int(1...50))) }
            if rng.chance(5) { data = Data(rng.bytes(rng.int(0...300))) }
            p.write("units/u/tests/audit/\(rng.pick(["fz", "oracles", "fixtures", "x"]))/Fz\(n).swift", data: data)
        }
        let reader = makeReader()
        let index = try await reader.index(of: p.root)
        checkInvariants(index, seed: seed, "random Swift files")
        // Each of those files can also be read as an evidence file.
        for n in 0..<80 {
            for folder in ["fz", "oracles", "fixtures", "x"] {
                let path = "units/u/tests/audit/\(folder)/Fz\(n).swift"
                if FileManager.default.fileExists(atPath: p.url(path).path) {
                    let error = await errorOf { () async throws(EvidenceError) -> EvidenceFile in try await reader.file(path, in: p.root) }
                    if let error { #expect(isUnreadable(error), "clause 4.1 (seed \(seed)): expected a file that exists to read or be unreadable, got \(error) for \(path)") }
                }
            }
        }
    }

    // clear-clause: evidence#2.3, evidence#2.4
    @Test("evidence#2.3: fuzz: random JSON records never crash the index or break a clause")
    func fuzzRecords() async throws {
        var rng = seededGenerator(103)
        let seed = rng.seed
        let p = Project()
        p.spec("a", tier: 2, body: ["- [1.1] THE A SHALL one.", "- [2.1] THE A SHALL two."])
        let report = Records.report(spec: "a", writtenAt: "2026-12-08T10:00:00Z", rows: [Records.Row(id: "1.1", result: "PASS", notes: "n")])
        let approval = Records.approval(spec: "a", ticket: "CV-1", at: "2026-12-08T10:00:00Z", evidence: "0123456789ab")
        let odd = ["{}", "[]", "null", "\"text\"", "123", "{\"written_at\": 5, \"verdict\": null, \"clauses\": \"x\"}", "{\"clauses\": [1, null, {\"id\": 5}, {\"id\": \"1.1\"}], \"written_at\": \"z\"}",
                   "{\"at\": [], \"ticket\": {}, \"by\": 1, \"evidence\": false}", "{\"written_at\": \"2026-12-08T10:00:00Z\"", "", "\u{FEFF}{}", "{\"clauses\": {\"1.1\": {\"result\": \"PASS\"}}, \"written_at\": \"2026-12-09T00:00:00Z\", \"verdict\": \"PASS\"}"]
        var records: [String: String] = [:]
        for n in 0..<60 {
            func mutate(_ text: String) -> String {
                if rng.chance(30) { return rng.pick(odd) }
                var bytes = Array(text.utf8)
                for _ in 0..<rng.int(0...6) where !bytes.isEmpty { bytes[rng.int(0...(bytes.count - 1))] = UInt8(truncatingIfNeeded: rng.next()) }
                if rng.chance(25), !bytes.isEmpty { bytes = Array(bytes.prefix(rng.int(0...(bytes.count - 1)))) }
                return String(decoding: bytes, as: UTF8.self)
            }
            records["a/reports/r\(n).json"] = mutate(report)
            records["a/approvals/CV-\(n)/gate2-evidence-2026-12-01T100000Z.json"] = mutate(approval)
        }
        records["a/reports/good.json"] = report
        try p.initGit()
        try p.commitRecords(records)
        let index = try await indexOf(p)
        checkInvariants(index, seed: seed, "random JSON records")
        #expect(index.records == .read, "clause 2.3 (seed \(seed)): expected the branch read despite damaged JSON files, got \(index.records)")
        #expect(index.spec("a")?.clauses.map(\.id) == ["1.1", "2.1"], "clause 2.3 (seed \(seed)): expected the clauses unchanged by damaged records, got \(String(describing: index.spec("a")?.clauses.map(\.id)))")
    }

    // clear-clause: evidence#2.1, evidence#2.2
    @Test("evidence#2.2: fuzz: damaged git files never crash the index and never give an unreadable repository no reason")
    func fuzzGitFiles() async throws {
        var rng = seededGenerator(104)
        let seed = rng.seed
        for round in 0..<24 {
            let p = try Big.project()
            switch round % 4 {
            case 1: try p.git(["gc", "-q", "--aggressive"])
            case 2: try p.git(["gc", "-q"]); try p.git(["pack-refs", "--all"])
            case 3: try p.git(["-c", "repack.useDeltaBaseOffset=false", "repack", "-adf", "-q"])
            default: break
            }
            var files: [URL] = []
            if let walker = FileManager.default.enumerator(at: p.url(".git"), includingPropertiesForKeys: [.isRegularFileKey]) {
                for case let url as URL in (walker.allObjects) where (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true { files.append(url) }
            }
            files.sort { $0.path < $1.path }
            for _ in 0..<rng.int(1...3) {
                let target = rng.pick(files)
                guard var bytes = try? Data(contentsOf: target) else { continue }
                switch rng.int(0...4) {
                case 0: try? FileManager.default.removeItem(at: target)
                case 1: bytes = bytes.prefix(rng.int(0...max(0, bytes.count - 1))); try? bytes.write(to: target)
                case 2: for _ in 0..<rng.int(1...8) where !bytes.isEmpty { bytes[rng.int(0...(bytes.count - 1))] ^= UInt8(truncatingIfNeeded: rng.next() | 1) }; try? bytes.write(to: target)
                case 3: try? Data(rng.bytes(rng.int(0...120))).write(to: target)
                default: bytes.append(contentsOf: rng.bytes(rng.int(1...40))); try? bytes.write(to: target)
                }
            }
            let index = try await indexOf(p)
            checkInvariants(index, seed: seed, "damaged git files, round \(round)")
            if case .unreadable(let reason) = index.records {
                #expect(!reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "clause 2.2 (seed \(seed)): round \(round): expected a reason with unreadable records, got an empty one")
            }
            #expect(index.specs.map(\.name) == ["a", "b"], "clause 2.1 (seed \(seed)): round \(round): expected specs a and b listed whatever git holds, got \(index.specs.map(\.name))")
        }
    }

    // clear-clause: evidence#2.1
    @Test("evidence#2.1: fuzz: hostile .git shapes never crash the index")
    func fuzzGitShapes() async throws {
        var rng = seededGenerator(105)
        let seed = rng.seed
        let shapes: [(String, (Project) throws -> Void)] = [
            ("empty .git folder", { try FileManager.default.createDirectory(at: $0.url(".git"), withIntermediateDirectories: true) }),
            ("empty .git file", { $0.write(".git", "") }),
            ("garbage .git file", { $0.write(".git", "no pointer here\n") }),
            ("gitdir to nowhere", { $0.write(".git", "gitdir: /nonexistent/\(UUID().uuidString)\n") }),
            ("gitdir to itself", { $0.write(".git", "gitdir: \($0.url(".git").path)\n") }),
            ("gitdir to the project folder", { $0.write(".git", "gitdir: \($0.root.path)\n") }),
            ("gitdir relative with ..", { $0.write(".git", "gitdir: ../../../../../..\n") }),
            ("random bytes .git file", { [bytes = rng.bytes(200)] in $0.write(".git", data: Data(bytes)) }),
            ("a symlink loop", { try FileManager.default.createSymbolicLink(at: $0.url(".git"), withDestinationURL: $0.url(".git")) }),
            ("garbage refs", { p in
                try FileManager.default.createDirectory(at: p.url(".git/refs/heads"), withIntermediateDirectories: true)
                p.write(".git/refs/heads/clear-records", "not a hash\n")
            }),
            ("ref to a missing object", { p in
                try FileManager.default.createDirectory(at: p.url(".git/refs/heads"), withIntermediateDirectories: true)
                p.write(".git/refs/heads/clear-records", String(repeating: "ab", count: 20) + "\n")
            }),
            ("garbage packed-refs", { p in
                try FileManager.default.createDirectory(at: p.url(".git"), withIntermediateDirectories: true)
                p.write(".git/packed-refs", "# pack-refs\n^\nzzz refs/heads/clear-records\n" + String(repeating: "0", count: 40) + " refs/heads/clear-records\n")
            }),
            ("a ref that is a folder", { try FileManager.default.createDirectory(at: $0.url(".git/refs/heads/clear-records"), withIntermediateDirectories: true) }),
            ("ref with symbolic content", { p in
                try FileManager.default.createDirectory(at: p.url(".git/refs/heads"), withIntermediateDirectories: true)
                p.write(".git/refs/heads/clear-records", "ref: refs/heads/clear-records\n")
            }),
        ]
        for (label, make) in shapes {
            let p = Project()
            p.specA()
            try make(p)
            let index = try await indexOf(p)
            checkInvariants(index, seed: seed, label)
            #expect(index.specs.map(\.name) == ["a"], "clause 2.1 (seed \(seed)): \(label): expected spec a listed, got \(index.specs.map(\.name))")
            if case .unreadable(let reason) = index.records { #expect(!reason.isEmpty, "clause 2.1 (seed \(seed)): \(label): expected a reason with unreadable records") }
            #expect(index.records != .read || index.spec("a")?.report == nil, "clause 2.1 (seed \(seed)): \(label): expected no report from a hostile .git, got \(String(describing: index.spec("a")?.report))")
        }
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: fuzz: random paths and files never crash file(_:in:) and only ever give a file under tests/audit")
    func fuzzPaths() async throws {
        var rng = seededGenerator(106)
        let seed = rng.seed
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        p.write("README.md", "outside readme\n")
        p.write("units/u/tests/audit/a/Binary.swift", data: Data(rng.bytes(300)))
        p.write("units/u/tests/audit/a/Empty.swift", data: Data())
        p.write("units/u/tests/audit/a/Good.swift", "struct Good {}\n")
        try FileManager.default.createDirectory(at: p.url("units/u/tests/audit/a/Folder.swift"), withIntermediateDirectories: true)
        let pieces = ["units", "u", "tests", "audit", "a", "..", ".", "", "oracles", "Good.swift", "README.md", "Binary.swift", "Folder.swift", "ü", " ", "x/y", "%2e%2e", "*", "~"]
        let reader = makeReader()
        for _ in 0..<300 {
            let path = (0..<rng.int(0...9)).map { _ in rng.pick(pieces) }.joined(separator: rng.pick(["/", "/", "//"]))
            let outcome = await errorOf { () async throws(EvidenceError) -> EvidenceFile in try await reader.file(path, in: p.root) }
            if outcome == nil, let file = try? await reader.file(path, in: p.root) {
                #expect(!file.text.contains("outside readme"), "clause 4.1 (seed \(seed)): expected no file outside tests/audit, but \(path.debugDescription) gave README.md's text")
            }
        }
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: must not give a file outside tests/audit through .. segments")
    func mustNotEscape() async throws {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        p.write("README.md", "outside readme\n")
        p.write("units/u/tests/audit/a/Good.swift", "struct Good {}\n")
        let reader = makeReader()
        for path in ["units/u/tests/audit/../../../../README.md", "units/u/tests/audit/a/../../../../../README.md", "units/u/tests/audit/../../src/X.swift"] {
            let outcome = try? await reader.file(path, in: p.root)
            #expect(outcome == nil, "clause 4.1: expected an error for \(path), which leaves tests/audit, got a file with text \(outcome?.text.debugDescription ?? "")")
        }
    }
}
