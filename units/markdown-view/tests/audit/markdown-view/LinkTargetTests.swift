import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: link targets")
struct LinkTargetTests {
    static func target(_ href: String, _ doc: String) -> MarkdownLinkTarget {
        MarkdownViewUnit.linkTarget(forHref: href, inDocumentAt: doc)
    }

    static func isExternal(_ t: MarkdownLinkTarget) -> Bool { if case .external = t { return true } else { return false } }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: external addresses")
    func external() {
        let a = Self.target("https://example.com/docs", "docs/guide.md")
        #expect(a == .external(URL(string: "https://example.com/docs")!), "clause 4.1: expected .external(https://example.com/docs), got \(a)")
        let m = Self.target("MAILTO:me@example.com", "docs/guide.md")
        #expect(m == .external(URL(string: "MAILTO:me@example.com")!), "clause 4.1: expected .external(MAILTO:me@example.com), got \(m)")
        let h = Self.target("HTTP://Example.com", "docs/guide.md")
        #expect(Self.isExternal(h), "clause 4.1: expected .external for HTTP://Example.com, got \(h)")
        let spaced = Self.target("  https://example.com/x \n", "a.md")
        #expect(spaced == .external(URL(string: "https://example.com/x")!), "clause 4.1: expected trimmed .external(https://example.com/x), got \(spaced)")
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: relative paths, fragment and query dropped")
    func relativePaths() {
        let cases: [(String, String, MarkdownLinkTarget)] = [
            ("../clear/rules.md", "docs/guide.md", .localFile("clear/rules.md")),
            ("other.md#part", "docs/guide.md", .localFile("docs/other.md")),
            ("other.md?raw=1", "docs/guide.md", .localFile("docs/other.md")),
        ]
        for (href, doc, expected) in cases {
            let got = Self.target(href, doc)
            #expect(got == expected, "clause 4.1: (\(href), \(doc)) expected \(expected), got \(got)")
        }
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: percent-escapes are decoded")
    func percentEscapes() {
        let cases: [(String, String, MarkdownLinkTarget)] = [
            ("sub%20dir/x.md", "docs/guide.md", .localFile("docs/sub dir/x.md")),
            ("sub dir/x.md", "docs/guide.md", .localFile("docs/sub dir/x.md")),
            ("%E2%9C%93.md", "a.md", .localFile("✓.md")),
        ]
        for (href, doc, expected) in cases {
            let got = Self.target(href, doc)
            #expect(got == expected, "clause 4.1: (\(href), \(doc)) expected \(expected), got \(got)")
        }
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: root-relative, dot names, trimming")
    func normalisation() {
        let cases: [(String, String, MarkdownLinkTarget)] = [
            ("/specs/a.md", "docs/guide.md", .localFile("specs/a.md")),
            ("./x.md", "README.md", .localFile("x.md")),
            ("a/../../b.md", "docs/guide.md", .localFile("b.md")),
            ("./", "docs/guide.md", .localFile("docs")),
            ("  x.md  ", "a.md", .localFile("x.md")),
        ]
        for (href, doc, expected) in cases {
            let got = Self.target(href, doc)
            #expect(got == expected, "clause 4.1: (\(href.debugDescription), \(doc)) expected \(expected), got \(got)")
        }
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: escaped slashes and hashes, colons in paths")
    func escapedAndColons() {
        let cases: [(String, String, MarkdownLinkTarget)] = [
            ("a%2Fb.md", "docs/guide.md", .localFile("docs/a/b.md")),
            ("a%23b.md", "a.md", .localFile("a#b.md")),
            ("./a:b.md", "a.md", .localFile("a:b.md")),
            ("notes/v1:2.md", "a.md", .localFile("notes/v1:2.md")),
        ]
        for (href, doc, expected) in cases {
            let got = Self.target(href, doc)
            #expect(got == expected, "clause 4.1: (\(href), \(doc)) expected \(expected), got \(got)")
        }
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: addresses URL(string:) reads or cannot read")
    func urlReading() {
        let spaced = Self.target("https://example.com/a b", "a.md")
        #expect(spaced == .external(URL(string: "https://example.com/a b")!), "clause 4.1: expected .external(https://example.com/a%20b), got \(spaced)")
        if case .external(let url) = spaced { #expect(url.absoluteString == "https://example.com/a%20b", "clause 4.1: expected https://example.com/a%20b, got \(url.absoluteString)") }
        let bad = Self.target("https://exa mple.com", "a.md")
        #expect(bad == .ignored, "clause 4.1: expected .ignored for https://exa mple.com, got \(bad)")
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: ignored paths and addresses")
    func ignoredPaths() {
        let cases: [(String, String)] = [
            ("../x.md", "README.md"), ("..", "docs/guide.md"), ("#intro", "a.md"), ("", "a.md"),
            ("//example.com/x.md", "a.md"), ("%zz.md", "a.md"),
            ("   ", "a.md"), ("../../x.md", "docs/guide.md"), (".", "a.md"), ("/", "docs/guide.md"), ("docs/..", "a.md"),
            ("%", "a.md"), ("x%2", "a.md"), ("%FF.md", "a.md"), ("?x=1", "a.md"), ("a:b.md", "a.md"), ("https://exa mple.com", "a.md"),
        ]
        for (href, doc) in cases {
            let got = Self.target(href, doc)
            #expect(got == .ignored, "clause 4.1: (\(href.debugDescription), \(doc)) expected .ignored, got \(got)")
        }
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: other schemes are ignored")
    func otherSchemes() {
        for href in ["ftp://example.com/f", "file:///etc/hosts", "javascript:alert(1)", "JavaScript:alert(1)", "tel:123", "data:text/html,hi", "x-apple.systempreferences:", " javascript:alert(1)", "FILE:///etc/hosts"] {
            let got = Self.target(href, "docs/guide.md")
            #expect(got == .ignored, "clause 4.1: (\(href.debugDescription)) expected .ignored, got \(got)")
        }
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: property, generated relative addresses agree with the oracle")
    func property() {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let names = ["a", "b.md", "sub dir", "sub%20dir", "x.md", "%E2%9C%93", "a%2Fb", "a%23b", "%FF", "a:b", "v1:2", "docs", "img", "..", ".", "", "..", "%zz", "Ünï.md", "a b"]
        let docs = ["a.md", "docs/guide.md", "a/b/c.md", "x y/z.md", "README.md", "d/e.md"]
        let prefixes = ["", "", "", "/", "./", "../", "../../"]
        let suffixes = ["", "", "", "#frag", "?q=1", "#a?b", "?a#b", "#"]
        let pads = ["", "", " ", "  ", "\t", "\n"]
        let schemes = ["http", "HTTPS", "Http", "mailto", "MAILTO", "ftp", "file", "javascript", "tel", "data", "x-app"]
        var seen = Set<String>()
        for round in 0..<300 {
            let href: String
            if round % 10 == 0 {
                href = pads.randomElement(using: &rng)! + schemes.randomElement(using: &rng)! + ":" + ["//example.com/x", "x@y.z", "alert(1)", ""].randomElement(using: &rng)! + pads.randomElement(using: &rng)!
            } else {
                let count = Int.random(in: 0...5, using: &rng)
                let body = (0..<count).map { _ in names.randomElement(using: &rng)! }.joined(separator: "/")
                href = pads.randomElement(using: &rng)! + prefixes.randomElement(using: &rng)! + body + suffixes.randomElement(using: &rng)! + pads.randomElement(using: &rng)!
            }
            let doc = docs.randomElement(using: &rng)!
            seen.insert(href)
            let expected = LinkTargetOracle.target(href: href, documentPath: doc)
            let got = Self.target(href, doc)
            #expect(got == expected, "clause 4.1 (seed \(seed), round \(round)): (\(href.debugDescription), \(doc)) expected \(expected), got \(got)")
        }
        #expect(seen.count >= 100, "clause 4.1: generated only \(seen.count) distinct addresses (seed \(seed))")
    }

    // clear-clause: markdown-view#4.1
    @Test("markdown-view#4.1: fuzz, any string gives a well-formed target")
    func fuzz() {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let alphabet = Array("abcXYZ019 ./\\:#?%&=+-_~é✓\u{0}\n\t@;,\"'<>[]{}|^`").map(String.init) + ["%2F", "%2e", "%00", "..", "http", "mailto:", "//", "%"]
        for round in 0..<500 {
            let href = (0..<Int.random(in: 0...30, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! }.joined()
            let doc = ["a.md", "docs/guide.md", "a/b/c.md"].randomElement(using: &rng)!
            switch Self.target(href, doc) {
            case .localFile(let p):
                let names = p.split(separator: "/", omittingEmptySubsequences: false)
                #expect(!p.isEmpty && !p.hasPrefix("/") && !names.contains { $0.isEmpty || $0 == "." || $0 == ".." },
                        "clause 4.1 (seed \(seed), round \(round)): (\(href.debugDescription)) gave a malformed local path \(p.debugDescription)")
            case .external(let url):
                #expect(["http", "https", "mailto"].contains((url.scheme ?? "").lowercased()),
                        "clause 4.1 / web-content-safety#2.3 (seed \(seed), round \(round)): (\(href.debugDescription)) gave external with scheme \(url.scheme ?? "nil")")
            case .ignored: break
            }
        }
    }
}
