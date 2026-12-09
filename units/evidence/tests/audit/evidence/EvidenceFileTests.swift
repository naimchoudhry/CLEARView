import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 4.1: an evidence file and the oracle and fixture files it uses.
@Suite("evidence#4.1")
struct EvidenceFileTests {
    func file(_ path: String, in p: Project) async throws -> EvidenceFile {
        try await makeReader().file(path, in: p.root)
    }

    func project() -> Project {
        let p = Project()
        p.spec("a", body: ["- [1.1] THE A SHALL be."])
        return p
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: gives the file's text and the oracles and fixtures that declare a name it holds, in path order")
    func givesTextAndUses() async throws {
        let p = project()
        let text = "import Testing\n// Uses ZetaFixture and Alpha.\nlet x = Alpha()\nlet y = ZetaFixture.value — ünï\r\nlet z = Beta.value\n"
        p.write("units/u/tests/audit/a/ATests.swift", text)
        p.write("units/u/tests/audit/oracles/Alpha.swift", "struct Alpha {}\n")
        p.write("units/u/tests/audit/fixtures/ZetaFixture.swift", "nonisolated enum ZetaFixture {\n    static let value = 1\n}\n")
        p.write("units/u/tests/audit/fixtures/Beta.swift", "protocol Beta {}\n")
        p.write("units/u/tests/audit/oracles/Unused.swift", "struct Unused {}\n")
        let f = try await file("units/u/tests/audit/a/ATests.swift", in: p)
        #expect(f.path == "units/u/tests/audit/a/ATests.swift", "clause 4.1: expected the path as asked, got \(f.path)")
        #expect(f.text == text, "clause 4.1: expected the file's exact text, got \(f.text.debugDescription)")
        let want = ["units/u/tests/audit/fixtures/Beta.swift", "units/u/tests/audit/fixtures/ZetaFixture.swift", "units/u/tests/audit/oracles/Alpha.swift"]
        #expect(f.uses == want, "clause 4.1: expected uses \(want) in path order, got \(f.uses)")
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: a Swift file declares a name after attributes and modifiers with each of the nine keywords")
    func declarationForms() async throws {
        let p = project()
        let decls = [
            "struct DStruct {}", "class DClass {}", "enum DEnum {}", "actor DActor {}", "protocol DProtocol {}", "typealias DAlias = Int",
            "func dFunc() {}", "let dLet = 1", "var dVar = 2", "@MainActor final class DAttr {}", "@discardableResult nonisolated public func dMods() {}",
            "@MainActor @Sendable public struct DTwoAttrs {}", "public final class DPublic {}", "func dGeneric<T>(_ x: T) {}",
        ]
        let names = ["DStruct", "DClass", "DEnum", "DActor", "DProtocol", "DAlias", "dFunc", "dLet", "dVar", "DAttr", "dMods", "DTwoAttrs", "DPublic", "dGeneric"]
        p.write("units/u/tests/audit/oracles/Decls.swift", decls.joined(separator: "\n") + "\n")
        for name in names {
            p.write("units/u/tests/audit/a/Uses\(name).swift", "let r = \(name)\n")
            let f = try await file("units/u/tests/audit/a/Uses\(name).swift", in: p)
            #expect(f.uses == ["units/u/tests/audit/oracles/Decls.swift"], "clause 4.1: expected the file holding `\(name)` to use Decls.swift, got \(f.uses)")
        }
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: must not count a name that is part of a longer one, a declaration on an indented line, or a file outside tests/audit")
    func mustNot() async throws {
        let p = project()
        p.write("units/u/tests/audit/oracles/Names.swift", "struct Word {}\nstruct Found {\n    func inner() {}\n    struct Nested {}\n    let member = 1\n}\n")
        p.write("units/u/tests/audit/fixtures/Tabbed.swift", "\tstruct Tabbed {}\n  let spaced = 1\n// struct Commented\nextension Word {}\n")
        // Declared outside the oracles and fixtures folders of tests/audit.
        p.write("units/u/src/Src.swift", "struct FromSrc {}\n")
        p.write("units/u/tests/unit/Unit.swift", "struct FromUnitTests {}\n")
        p.write("units/u/tests/audit/a/Helper.swift", "struct FromSpecFolder {}\n")
        p.write("units/u/tests/FromTests.swift", "struct FromTestsFolder {}\n")
        p.write("units/v/tests/audit/oracles/Other.swift", "struct FromOtherUnit {}\n")
        p.write("units/u/tests/audit/fixtures/notes.md", "struct FromMarkdown {}\n")
        let longer = "let a = Words\nlet b = MyWord\nlet c = Word2\nlet d = WordFound\nlet e = FoundWord\nlet f = Found_x\nlet g = _Word\n"
        p.write("units/u/tests/audit/a/Longer.swift", longer)
        let none = try await file("units/u/tests/audit/a/Longer.swift", in: p)
        #expect(none.uses == [], "clause 4.1: expected no use when names appear only inside longer names, got \(none.uses)")
        let text = "inner Nested member Tabbed spaced Commented FromSrc FromUnitTests FromSpecFolder FromTestsFolder FromOtherUnit FromMarkdown\n"
        p.write("units/u/tests/audit/a/Indented.swift", text)
        let indented = try await file("units/u/tests/audit/a/Indented.swift", in: p)
        #expect(indented.uses == [], "clause 4.1: expected no use of indented declarations or files outside oracles and fixtures, got \(indented.uses)")
        p.write("units/u/tests/audit/a/Whole.swift", "// Word.\n(Found)\n")
        let whole = try await file("units/u/tests/audit/a/Whole.swift", in: p)
        #expect(whole.uses == ["units/u/tests/audit/oracles/Names.swift"], "clause 4.1: expected Names.swift used for whole words Word and Found (in a comment and in brackets), got \(whole.uses)")
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: a file in oracles or fixtures is left out of its own uses but may use the others")
    func itselfLeftOut() async throws {
        let p = project()
        p.write("units/u/tests/audit/oracles/AOracle.swift", "struct AOracle {\n    let f = AFixture()\n    static func make() -> AOracle { AOracle() }\n}\n")
        p.write("units/u/tests/audit/fixtures/AFixture.swift", "final class AFixture { let o = AOracle.self }\n")
        let oracle = try await file("units/u/tests/audit/oracles/AOracle.swift", in: p)
        #expect(oracle.uses == ["units/u/tests/audit/fixtures/AFixture.swift"], "clause 4.1: expected the oracle to use only AFixture.swift (itself left out), got \(oracle.uses)")
        let fixture = try await file("units/u/tests/audit/fixtures/AFixture.swift", in: p)
        #expect(fixture.uses == ["units/u/tests/audit/oracles/AOracle.swift"], "clause 4.1: expected the fixture to use only AOracle.swift, got \(fixture.uses)")
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: example: ATests.swift uses AOracle.swift only, not the indented helper or AFixtureLater")
    func exampleUses() async throws {
        let p = project()
        p.write("units/u/tests/audit/oracles/AOracle.swift", "struct AOracle {\n    func helper() {}\n}\n")
        p.write("units/u/tests/audit/fixtures/AFixture.swift", "@MainActor final class AFixture {}\n")
        p.write("units/u/tests/audit/a/ATests.swift", "AOracle.expected(helper())\nAFixtureLater\n")
        let f = try await file("units/u/tests/audit/a/ATests.swift", in: p)
        #expect(f.uses == ["units/u/tests/audit/oracles/AOracle.swift"], "clause 4.1: expected [units/u/tests/audit/oracles/AOracle.swift], got \(f.uses)")
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: example: an AOracle declared in another unit's oracles is not used")
    func exampleOtherUnit() async throws {
        let p = project()
        p.write("units/v/tests/audit/oracles/VOracle.swift", "struct AOracle {}\n")
        p.write("units/u/tests/audit/a/ATests.swift", "AOracle.expected(helper())\n")
        let f = try await file("units/u/tests/audit/a/ATests.swift", in: p)
        #expect(f.uses == [], "clause 4.1: expected no use of another unit's VOracle.swift, got \(f.uses)")
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: example: a missing evidence file is can't read, a file outside tests/audit is not an evidence file")
    func exampleErrors() async throws {
        let p = project()
        p.write("README.md", "# Readme\n")
        p.write("units/u/src/X.swift", "struct X {}\n")
        p.write("units/u/tests/unit/UTests.swift", "struct U {}\n")
        p.write("specs/a/notes.md", "x\n")
        let reader = makeReader()
        let gone = await errorOf { () async throws(EvidenceError) -> EvidenceFile in try await reader.file("units/u/tests/audit/a/Gone.swift", in: p.root) }
        #expect(isUnreadable(gone), "clause 4.1: expected \"can't read\" (.unreadable) for a missing evidence file, got \(String(describing: gone))")
        for path in ["README.md", "units/u/src/X.swift", "units/u/tests/unit/UTests.swift", "specs/a/notes.md"] {
            let error = await errorOf { () async throws(EvidenceError) -> EvidenceFile in try await reader.file(path, in: p.root) }
            #expect(error == .notAnEvidenceFile, "clause 4.1: expected notAnEvidenceFile for \(path), got \(String(describing: error))")
        }
    }

    // clear-clause: evidence#4.1
    @Test("evidence#4.1: property: generated oracles, fixtures and files give the uses the oracle finds")
    func propertyUses() async throws {
        var rng = seededGenerator(41)
        let seed = rng.seed
        let names = ["Alpha", "AlphaMore", "MoreAlpha", "Alpha2", "Beta", "beta", "Beta1", "gamma", "Gamma"]
        let junk = ["let", "x", "=", "(", ")", ".", ",", "//", "\"", "{", "}", "\n", "  ", "ü", "1"]
        let p = Project()
        var checked = 0, nonEmpty = 0
        for n in 0..<110 {
            let unit = "gu\(n)"
            let specName = String(format: "g%03d", n)
            p.spec(specName, units: "[\(unit)]", body: ["- [1.1] THE G SHALL be."])
            var candidates: [String: String] = [:]
            func declaration() -> String {
                let name = rng.pick(names)
                return rng.pick(["struct \(name) {}", "@MainActor final class \(name) {}", "nonisolated enum \(name) {}", "public protocol \(name) {}",
                                 "typealias \(name) = Int", "func \(name)<T>() {}", "let \(name) = 1", "var \(name): Int { 1 }", "actor \(name) {}",
                                 "    func \(name)() {}", "\tlet \(name) = 2", "// struct \(name) {}", "extension \(name) {}", "@discardableResult public func \(name)() {}"])
            }
            for k in 0..<rng.int(0...4) {
                let folder = rng.pick(["oracles", "fixtures"])
                let ext = rng.chance(10) ? "md" : "swift"
                let path = "units/\(unit)/tests/audit/\(folder)/F\(k).\(ext)"
                let count = rng.int(1...4)
                candidates[path] = (0..<count).map { _ in declaration() }.joined(separator: "\n") + "\n"
            }
            var decoys: [String: String] = [:]
            decoys["units/\(unit)/src/S.swift"] = declaration() + "\n"
            decoys["units/\(unit)/tests/unit/U.swift"] = declaration() + "\n"
            decoys["units/\(unit)/tests/audit/\(specName)/H.swift"] = declaration() + "\n"
            decoys["units/other\(n)/tests/audit/oracles/O.swift"] = declaration() + "\n"
            var targets: [String: String] = [:]
            for k in 0..<rng.int(1...3) {
                let count = rng.int(1...12)
                let separator = rng.pick([" ", "", "\n"])
                let body = (0..<count).map { _ in rng.chance(50) ? rng.pick(names) : rng.pick(junk) }.joined(separator: separator)
                targets["units/\(unit)/tests/audit/\(specName)/T\(k).swift"] = body
            }
            // Every fourth spec has a candidate whose name its first target holds, so that at least 27 targets have uses whatever the seed.
            if n % 4 == 0 {
                candidates["units/\(unit)/tests/audit/oracles/Forced.swift"] = "struct Forced\(n) {}\n"
                targets["units/\(unit)/tests/audit/\(specName)/T0.swift"] = (targets["units/\(unit)/tests/audit/\(specName)/T0.swift"] ?? "") + "\nForced\(n)\n"
            }
            let everything = candidates.merging(decoys) { $1 }.merging(targets) { $1 }
            for (path, text) in everything { p.write(path, text) }
            for (path, text) in targets {
                let want = UsesOracle.uses(text: text, itself: path, candidates: candidates)
                let got = try await makeReader().file(path, in: p.root)
                checked += 1
                if !want.isEmpty { nonEmpty += 1 }
                #expect(got.uses == want, "clause 4.1 (seed \(seed)): \(path) holding \(text.debugDescription) expected uses \(want), got \(got.uses)")
                #expect(got.text == text, "clause 4.1 (seed \(seed)): \(path) expected its exact text, got \(got.text.debugDescription)")
            }
            for (path, text) in candidates where path.hasSuffix(".swift") {
                let want = UsesOracle.uses(text: text, itself: path, candidates: candidates)
                let got = try await makeReader().file(path, in: p.root)
                checked += 1
                #expect(got.uses == want, "clause 4.1 (seed \(seed)): oracle/fixture \(path) holding \(text.debugDescription) expected uses \(want), got \(got.uses)")
            }
        }
        #expect(checked > 100 && nonEmpty > 20, "instrument fault (seed \(seed)): \(checked) files checked, \(nonEmpty) with uses; too few to test the rule")
    }
}
