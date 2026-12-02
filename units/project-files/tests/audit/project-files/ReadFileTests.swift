import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#5: reading a file", .timeLimit(.minutes(1)))
struct ReadFileTests {

    private func read(bytes: [UInt8], clause: String, sourceLocation: SourceLocation = #_sourceLocation) async throws -> String {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeBytes("f.md", bytes)
        let result = await readResult(sandbox.url("f.md"))
        return try #require(result.success, "clause \(clause): expected text, got \(result)", sourceLocation: sourceLocation)
    }

    private func scalars(_ s: String) -> [UInt32] { s.unicodeScalars.map(\.value) }

    // MARK: 5.1

    // clear-clause: project-files#5.1
    @Test("project-files#5.1: returns the contents decoded as UTF-8, without a leading byte-order mark")
    func decodesUTF8WithoutBOM() async throws {
        let text = "# Título 日本 😀\nline two\r\nend"
        let plain = try await read(bytes: Array(text.utf8), clause: "5.1")
        #expect(scalars(plain) == scalars(text), "clause 5.1: expected \(text.debugDescription), got \(plain.debugDescription)")
        let withBOM = try await read(bytes: [0xEF, 0xBB, 0xBF] + Array(text.utf8), clause: "5.1")
        #expect(scalars(withBOM) == scalars(text), "clause 5.1: expected \(text.debugDescription) without BOM, got \(withBOM.debugDescription)")
        let empty = try await read(bytes: [], clause: "5.1")
        #expect(empty.isEmpty, "clause 5.1: expected an empty text for an empty file, got \(empty.debugDescription)")
        let onlyBOM = try await read(bytes: [0xEF, 0xBB, 0xBF], clause: "5.1")
        #expect(onlyBOM.isEmpty, "clause 5.1: expected an empty text for a file holding only a BOM, got \(onlyBOM.debugDescription)")
    }

    // clear-clause: project-files#5.1
    @Test("project-files#5.1: reads the file as it is on disk at that moment, not a cached copy")
    func readsCurrentContents() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let reader = ProjectFilesUnit.makeReader()
        let url = sandbox.url("live.md")
        var seen: [String] = []
        for text in ["one", "two is longer", "3", ""] {
            try sandbox.writeFile("live.md", text)
            do throws(ProjectFilesError) { seen.append(try await reader.read(url)) } catch { seen.append("error \(error)") }
        }
        #expect(seen == ["one", "two is longer", "3", ""], "clause 5.1: expected [one, two is longer, 3, empty], got \(seen)")
    }

    // clear-clause: project-files#5.1
    @Test("project-files#5.1: example, a BOM then # A")
    func example51a() async throws {
        let actual = try await read(bytes: [0xEF, 0xBB, 0xBF, 0x23, 0x20, 0x41], clause: "5.1")
        #expect(actual == "# A", "clause 5.1: expected \"# A\", got \(actual.debugDescription)")
    }

    // clear-clause: project-files#5.1
    @Test("project-files#5.1: example, # followed by é")
    func example51b() async throws {
        let actual = try await read(bytes: [0x23, 0x20, 0xC3, 0xA9], clause: "5.1")
        #expect(scalars(actual) == [0x23, 0x20, 0xE9], "clause 5.1: expected \"# é\", got \(actual.debugDescription)")
    }

    // clear-clause: project-files#5.1
    @Test("project-files#5.1: example, write a read a, write b read b")
    func example51c() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        let url = sandbox.url("x.md")
        try sandbox.writeFile("x.md", "a")
        let first = await readResult(url)
        #expect(first.success == "a", "clause 5.1: expected \"a\", got \(first)")
        try sandbox.writeFile("x.md", "b")
        let second = await readResult(url)
        #expect(second.success == "b", "clause 5.1: expected \"b\", got \(second)")
    }

    // clear-clause: project-files#5.1
    @Test("project-files#5.1: property: valid text, with or without a BOM, comes back unchanged on 150 generated files")
    func propertyValidText() async {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        let pieces = ["a", "Z", "é", "日本", "😀", "\n", "\r\n", " ", "#", "\t", "ü", "\u{200B}", "\u{FFFD}", "x y"]
        var failures: [String] = []
        for index in 0..<150 {
            let text = (0..<rng.int(0...30)).map { _ in rng.pick(pieces) }.joined()
            let bom: [UInt8] = rng.chance(50) ? [0xEF, 0xBB, 0xBF] : []
            do {
                let sandbox = try Sandbox()
                defer { sandbox.cleanup() }
                try sandbox.writeBytes("f.md", bom + Array(text.utf8))
                let result = await readResult(sandbox.url("f.md"))
                guard let actual = result.success else { failures.append("case \(index): \(result)"); continue }
                if scalars(actual) != scalars(text) { failures.append("case \(index): expected \(text.debugDescription), got \(actual.debugDescription)") }
            } catch {
                failures.append("case \(index): instrument fault: \(error)")
            }
        }
        #expect(failures.isEmpty, "clause 5.1 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 5.2

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: replaces each invalid sequence with U+FFFD and returns the rest unchanged")
    func replacesInvalid() async throws {
        let bytes: [UInt8] = Array("# Tít".utf8) + [0xFF] + Array("le 日".utf8) + [0xFE, 0xFF] + Array("end\n".utf8)
        let actual = try await read(bytes: bytes, clause: "5.2")
        let expected = "# Tít\u{FFFD}le 日\u{FFFD}\u{FFFD}end\n"
        #expect(scalars(actual) == scalars(expected), "clause 5.2: expected \(expected.debugDescription), got \(actual.debugDescription)")
    }

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: must not fail, or drop the valid text around it")
    func invalidDoesNotFailOrDrop() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeBytes("f.md", [0xFF] + Array("keep this".utf8) + [0xFF])
        let result = await readResult(sandbox.url("f.md"))
        let text = try #require(result.success, "clause 5.2: expected text, got \(result)")
        #expect(text.contains("keep this"), "clause 5.2: expected the valid text kept, got \(text.debugDescription)")
        #expect(scalars(text) == scalars("\u{FFFD}keep this\u{FFFD}"), "clause 5.2: expected U+FFFD around the text, got \(text.debugDescription)")
    }

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: example, 41 FF 42")
    func example52() async throws {
        let actual = try await read(bytes: [0x41, 0xFF, 0x42], clause: "5.2")
        #expect(scalars(actual) == scalars("A\u{FFFD}B"), "clause 5.2: expected \"A\\u{FFFD}B\", got \(actual.debugDescription)")
    }

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: example, 41 FF FF 42 gives two replacement characters")
    func example52b() async throws {
        let actual = try await read(bytes: [0x41, 0xFF, 0xFF, 0x42], clause: "5.2")
        #expect(scalars(actual) == scalars("A\u{FFFD}\u{FFFD}B"), "clause 5.2: expected \"A\\u{FFFD}\\u{FFFD}B\", got \(actual.debugDescription)")
    }

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: example, 41 E2 9C 42 (a cut-off sequence) gives one replacement character")
    func example52c() async throws {
        let actual = try await read(bytes: [0x41, 0xE2, 0x9C, 0x42], clause: "5.2")
        #expect(scalars(actual) == scalars("A\u{FFFD}B"), "clause 5.2: expected \"A\\u{FFFD}B\", got \(actual.debugDescription)")
    }

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: property: valid pieces split by single invalid bytes come back joined by U+FFFD on 150 generated files")
    func propertyInvalidBytes() async {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        let pieces = ["a", "Z", "é", "日本", "😀", "\n", " ", "# t", "ü"]
        var failures: [String] = []
        for index in 0..<150 {
            var parts: [String] = []
            for _ in 0..<rng.int(1...6) { parts.append((0..<rng.int(0...4)).map { _ in rng.pick(pieces) }.joined()) }
            var bytes: [UInt8] = []
            for (i, part) in parts.enumerated() { if i > 0 { bytes.append(rng.pick([0xFF, 0xFE, 0xC0, 0xF8])) }; bytes += Array(part.utf8) }
            let expected = parts.joined(separator: "\u{FFFD}")
            do {
                let sandbox = try Sandbox()
                defer { sandbox.cleanup() }
                try sandbox.writeBytes("f.md", bytes)
                let result = await readResult(sandbox.url("f.md"))
                guard let actual = result.success else { failures.append("case \(index): \(result)"); continue }
                if scalars(actual) != scalars(expected) { failures.append("case \(index): expected \(expected.debugDescription), got \(actual.debugDescription)") }
            } catch {
                failures.append("case \(index): instrument fault: \(error)")
            }
        }
        #expect(failures.isEmpty, "clause 5.2 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // clear-clause: project-files#5.2
    @Test("project-files#5.2: fuzz: random bytes never fail and never alter valid text")
    func fuzzRandomBytes() async {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        var failures: [String] = []
        for index in 0..<150 {
            let bytes = (0..<rng.int(0...200)).map { _ in UInt8(truncatingIfNeeded: rng.next()) }
            do {
                let sandbox = try Sandbox()
                defer { sandbox.cleanup() }
                try sandbox.writeBytes("f.md", bytes)
                let result = await readResult(sandbox.url("f.md"))
                guard let actual = result.success else { failures.append("case \(index): \(result)"); continue }
                // Whatever the bytes, the text is Swift's own decoding (each maximal invalid sequence one U+FFFD), minus a leading BOM.
                var expected = String(decoding: bytes, as: UTF8.self)
                if expected.unicodeScalars.first == "\u{FEFF}" { expected.unicodeScalars.removeFirst() }
                if scalars(actual) != scalars(expected) { failures.append("case \(index): bytes \(bytes): expected \(expected.debugDescription), got \(actual.debugDescription)") }
                if actual.unicodeScalars.first == "\u{FEFF}" { failures.append("case \(index): leading BOM kept for \(bytes)") }
            } catch {
                failures.append("case \(index): instrument fault: \(error)")
            }
        }
        #expect(failures.isEmpty, "clause 5.2 (CLEAR_SEED=\(seed)): \(failures.prefix(3))")
    }

    // MARK: 5.3

    // clear-clause: project-files#5.3
    @Test("project-files#5.3: a file that doesn't exist throws .notFound")
    func missingFile() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        for rel in ["never.md", "no/such/dir/x.md"] {
            let result = await readResult(sandbox.url(rel))
            #expect(result.failure == .notFound, "clause 5.3: \(rel): expected .notFound, got \(result)")
        }
    }

    // clear-clause: project-files#5.3
    @Test("project-files#5.3: a file that can't be read throws .unreadable")
    func unreadableFile() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("secret.md", "# hidden\n")
        let effective = try sandbox.lock("secret.md")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let result = await readResult(sandbox.url("secret.md"))
        #expect(result.failure == .unreadable, "clause 5.3: expected .unreadable, got \(result)")
    }

    // clear-clause: project-files#5.3
    @Test("project-files#5.3: example, a deleted file and a file with permissions 000")
    func example53() async throws {
        let sandbox = try Sandbox()
        defer { sandbox.cleanup() }
        try sandbox.writeFile("gone.md", "# soon gone\n")
        try sandbox.remove("gone.md")
        let deleted = await readResult(sandbox.url("gone.md"))
        #expect(deleted.failure == .notFound, "clause 5.3: a deleted file: expected .notFound, got \(deleted)")
        try sandbox.writeFile("locked.md", "# locked\n")
        let effective = try sandbox.lock("locked.md")
        #expect(effective, "instrument fault: permissions 000 do not stop reading here (running as root?)")
        let locked = await readResult(sandbox.url("locked.md"))
        #expect(locked.failure == .unreadable, "clause 5.3: a file with permissions 000: expected .unreadable, got \(locked)")
        try sandbox.make(["folder/"])
        let folder = await readResult(sandbox.url("folder"))
        #expect(folder.failure == .unreadable, "clause 5.3: a folder: expected .unreadable, got \(folder)")
    }
}
