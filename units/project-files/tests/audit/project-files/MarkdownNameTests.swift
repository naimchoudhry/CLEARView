import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

@Suite("project-files#1: Markdown file names", .timeLimit(.minutes(1)))
struct MarkdownNameTests {
    private func isMD(_ name: String) -> Bool { ProjectFilesUnit.isMarkdownFileName(name) }

    // clear-clause: project-files#1.1
    @Test("project-files#1.1: .md and .markdown in any letter case after at least one character are Markdown names")
    func acceptsBothExtensionsInAnyCase() {
        for name in ["a.md", "a.MD", "a.Md", "a.mD", "a.markdown", "a.MARKDOWN", "a.MarkDown", "x y.md", "1.md", " .md", "md.md", "markdown.markdown"] {
            #expect(isMD(name), "clause 1.1: expected \(name) to be a Markdown name (true), got false")
        }
    }

    // clear-clause: project-files#1.1
    @Test("project-files#1.1: must not accept any other extension, or a name that is only the extension")
    func rejectsOtherNames() {
        for name in ["a.mdx", "a.txt", "a.md.txt", "a.mdown", "a.markdow", "a.markdownx", "a.mdd", "a.m", "a.md ", "a.md.", "amd", "a_md", "amarkdown",
                     "md", "markdown", ".md", ".MD", ".markdown", ".Markdown", "", ".", "README", "a.html"] {
            #expect(!isMD(name), "clause 1.1: expected \(name.debugDescription) not to be a Markdown name (false), got true")
        }
    }

    // clear-clause: project-files#1.1
    @Test("project-files#1.1: example, accepted names")
    func exampleAccepted() {
        let expected = true
        for name in ["requirements.md", "NOTES.MD", "guide.Markdown", "a.b.md"] {
            let actual = isMD(name)
            #expect(actual == expected, "clause 1.1: \(name): expected \(expected), got \(actual)")
        }
    }

    // clear-clause: project-files#1.1
    @Test("project-files#1.1: example, rejected names")
    func exampleRejected() {
        let expected = false
        for name in ["notes.txt", "page.mdx", "x.md.txt", "md", ".md", "README"] {
            let actual = isMD(name)
            #expect(actual == expected, "clause 1.1: \(name): expected \(expected), got \(actual)")
        }
    }

    // clear-clause: project-files#1.1
    @Test("project-files#1.1: property: agrees with the oracle on 400 generated names")
    func propertyAgreesWithOracle() {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        let stems = ["", "a", "x.y", "md", "markdown", " ", "Notes 2", "é", "日本", "A-b_c", "m.d"]
        let exts = [".md", ".MD", ".Md", ".markdown", ".MarkDown", ".MARKDOWN", ".mdx", ".txt", ".md.txt", "md", "markdown", "", ".mdown", ".", ".m", ".markdown ", ".md.md"]
        var failures: [String] = []
        for _ in 0..<400 {
            let name = rng.pick(stems) + rng.pick(exts)
            let expected = ListingOracle.isMarkdownName(name)
            let actual = isMD(name)
            if expected != actual { failures.append("\(name.debugDescription): expected \(expected), got \(actual)") }
        }
        #expect(failures.isEmpty, "clause 1.1 (CLEAR_SEED=\(seed)): \(failures.prefix(5))")
    }

    // clear-clause: project-files#1.1
    @Test("project-files#1.1: fuzz: arbitrary text never crashes, and an exact suffix after a character is accepted")
    func fuzzArbitraryNames() {
        let seed = AuditSeed.current()
        var rng = SplitMix64(seed: seed)
        let pool = Array("abcXYZ019 .-_%#é日本😀\tmdkarwon").map(String.init)
        var failures: [String] = []
        for _ in 0..<300 {
            var name = ""
            for _ in 0..<rng.int(0...12) { name += rng.pick(pool) }
            _ = isMD(name)
            let withExt = name + "z" + rng.pick([".md", ".markdown", ".MD"])
            if !isMD(withExt) { failures.append(withExt.debugDescription) }
        }
        #expect(failures.isEmpty, "clause 1.1 (CLEAR_SEED=\(seed)): names with an extension after a character were rejected: \(failures.prefix(5))")
    }
}
