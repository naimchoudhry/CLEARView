import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("web-content-safety: local files")
struct LocalFilesTests {
    static let secret = Data("top secret outside the opened folder".utf8)

    /// root P: img/a.png, img/b.png, top.png, link.png -> ../Q/secret.png, inner.png -> img/a.png,
    /// linkdir -> ../Q, innerdir -> img; sibling Q/secret.png outside the root.
    struct Tree {
        let temp = TempFolder()
        var root: URL { temp.url.appendingPathComponent("P", isDirectory: true) }
        init() {
            temp.write(PNGFixtures.a, to: "P/img/a.png")
            temp.write(PNGFixtures.b, to: "P/img/b.png")
            temp.write(PNGFixtures.b, to: "P/top.png")
            temp.write(LocalFilesTests.secret, to: "Q/secret.png")
            temp.link("P/link.png", to: temp.url.appendingPathComponent("Q/secret.png"))
            temp.link("P/inner.png", to: temp.url.appendingPathComponent("P/img/a.png"))
            temp.link("P/linkdir", to: temp.url.appendingPathComponent("Q"))
            temp.link("P/innerdir", to: temp.url.appendingPathComponent("P/img"))
        }
    }

    static func response(_ text: String, _ root: URL?) -> MarkdownFileResponse {
        MarkdownViewUnit.fileResponse(for: URL(string: text)!, root: root)
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: a file inside the folder is served with its bytes and type")
    func servesFile() {
        let t = Tree(); defer { t.temp.remove() }
        let got = Self.response("clearview://project/img/a.png", t.root)
        #expect(got == .file(data: PNGFixtures.a, mimeType: "image/png"), "clause 3.1: expected .file(a.png bytes, image/png), got \(got)")
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: missing files and folders are not found")
    func missingAndFolders() {
        let t = Tree(); defer { t.temp.remove() }
        for text in ["clearview://project/missing.png", "clearview://project/img/", "clearview://project/img", "clearview://project/", "clearview://project", "clearview://project/innerdir", "clearview://project/img/missing/a.png"] {
            let got = Self.response(text, t.root)
            #expect(got == .notFound, "clause 3.1: expected .notFound for \(text), got \(got)")
        }
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: symbolic links are followed only inside the folder")
    func symlinks() {
        let t = Tree(); defer { t.temp.remove() }
        let out = Self.response("clearview://project/link.png", t.root)
        #expect(out == .notFound, "clause 3.1: expected .notFound for a link pointing outside the folder, got \(out)")
        let inner = Self.response("clearview://project/inner.png", t.root)
        #expect(inner == .file(data: PNGFixtures.a, mimeType: "image/png"), "clause 3.1: expected .file(a.png bytes) for a link inside the folder, got \(inner)")
        let outDir = Self.response("clearview://project/linkdir/secret.png", t.root)
        #expect(outDir == .notFound, "clause 3.1: expected .notFound for a file reached through a folder link pointing outside, got \(outDir)")
        let innerDir = Self.response("clearview://project/innerdir/b.png", t.root)
        #expect(innerDir == .file(data: PNGFixtures.b, mimeType: "image/png"), "clause 3.1: expected .file(b.png bytes) through a folder link inside the folder, got \(innerDir)")
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: dot-dot in the address cannot reach outside, escaped or not")
    func dotDot() {
        let t = Tree(); defer { t.temp.remove() }
        for text in ["clearview://project/%2E%2E/Q/secret.png", "clearview://project/%2e%2e/Q/secret.png", "clearview://project/../Q/secret.png", "clearview://project/img/../../Q/secret.png",
                     "clearview://project/img/%2E%2E/%2E%2E/Q/secret.png", "clearview://project/..%2FQ/secret.png", "clearview://project/img/..%2F..%2FQ%2Fsecret.png"] {
            let got = Self.response(text, t.root)
            if case .file(let data, _) = got {
                #expect(data != Self.secret, "clause 3.1: \(text) served a file from outside the opened folder")
            }
        }
        let literal = Self.response("clearview://project/%2E%2E/Q/secret.png", t.root)
        #expect(literal == .notFound, "clause 3.1: expected .notFound for %2E%2E/Q/secret.png, got \(literal)")
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: other hosts and no folder are not found")
    func otherHostAndNilRoot() {
        let t = Tree(); defer { t.temp.remove() }
        let other = Self.response("clearview://other/img/a.png", t.root)
        #expect(other == .notFound, "clause 3.1: expected .notFound for host other, got \(other)")
        for text in ["clearview://project/img/a.png", "clearview://project/", "clearview://project/missing.png", "clearview://other/x"] {
            let got = Self.response(text, nil)
            #expect(got == .notFound, "clause 3.1: expected .notFound with no root for \(text), got \(got)")
        }
        let wrongScheme = Self.response("https://project/img/a.png", t.root)
        #expect(wrongScheme == .notFound, "clause 3.1: expected .notFound for a non-clearview address, got \(wrongScheme)")
        let missingRoot = Self.response("clearview://project/img/a.png", t.temp.url.appendingPathComponent("NoSuchFolder"))
        #expect(missingRoot == .notFound, "clause 3.1: expected .notFound when the root does not exist, got \(missingRoot)")
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: property, generated addresses never serve a file from outside the folder")
    func property() {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let t = Tree(); defer { t.temp.remove() }
        let names = ["img", "a.png", "b.png", "top.png", "missing", "..", "%2E%2E", "%2e%2e", ".", "link.png", "linkdir", "innerdir", "inner.png", "secret.png", "Q", "P", "", "%2F", "..%2F"]
        let inside: [Data] = [PNGFixtures.a, PNGFixtures.b]
        var served = 0
        for round in 0..<300 {
            let count = Int.random(in: 1...6, using: &rng)
            let path = (0..<count).map { _ in names.randomElement(using: &rng)! }.joined(separator: "/")
            guard let url = URL(string: "clearview://project/\(path)") else { continue }
            let got = MarkdownViewUnit.fileResponse(for: url, root: t.root)
            if case .file(let data, _) = got {
                served += 1
                #expect(inside.contains(data), "clause 3.1 (seed \(seed), round \(round)): \(url) served bytes that are not a file inside the folder (secret: \(data == Self.secret))")
            }
        }
        // Plain, escaped-free paths agree with a dictionary.
        let known: [String: Data] = ["img/a.png": PNGFixtures.a, "img/b.png": PNGFixtures.b, "top.png": PNGFixtures.b, "inner.png": PNGFixtures.a, "innerdir/b.png": PNGFixtures.b]
        for (path, bytes) in known {
            let got = Self.response("clearview://project/\(path)", t.root)
            #expect(got == .file(data: bytes, mimeType: "image/png"), "clause 3.1 (seed \(seed)): expected \(path) to be served, got \(got)")
        }
    }

    // clear-clause: web-content-safety#3.1
    @Test("web-content-safety#3.1: fuzz, odd addresses never crash and never serve outside the folder")
    func fuzz() {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let t = Tree(); defer { t.temp.remove() }
        let parts = ["clearview://project/", "clearview://", "project", "/", "%", "%00", "%2E", "..", ".", "a.png", "img", "Q", "secret.png", "é", "%C3%A9", "\u{0}", "?x=1", "#f", " ", "%20", "\\", "~", "link.png", "linkdir"]
        for round in 0..<500 {
            let text = (0..<Int.random(in: 1...10, using: &rng)).map { _ in parts.randomElement(using: &rng)! }.joined()
            guard let url = URL(string: text) else { continue }
            let got = MarkdownViewUnit.fileResponse(for: url, root: round % 7 == 0 ? nil : t.root)
            if case .file(let data, _) = got {
                #expect([PNGFixtures.a, PNGFixtures.b].contains(data), "clause 3.1 (seed \(seed), round \(round)): \(text.debugDescription) served bytes from outside the opened folder")
                #expect(round % 7 != 0, "clause 3.1 (seed \(seed), round \(round)): served a file with no folder open for \(text.debugDescription)")
            }
        }
    }

    // clear-clause: web-content-safety#3.2
    @Test("web-content-safety#3.2: MIME types for png, jpg, svg and no extension")
    func mimeTypes() {
        let t = TempFolder(); defer { t.remove() }
        let expected = ["a.png": "image/png", "a.jpg": "image/jpeg", "a.svg": "image/svg+xml", "notes": "application/octet-stream"]
        for (name, mime) in expected {
            t.write(Data("x".utf8), to: name)
            let got = Self.response("clearview://project/\(name)", t.url)
            #expect(got == .file(data: Data("x".utf8), mimeType: mime), "clause 3.2: expected \(name) as \(mime), got \(got)")
        }
    }

    // clear-clause: web-content-safety#3.2
    @Test("web-content-safety#3.2: extension case, gif, webp and an unknown extension")
    func moreMimeTypes() {
        let t = TempFolder(); defer { t.remove() }
        let expected = ["b.PNG": "image/png", "c.gif": "image/gif", "e.webp": "image/webp", "f.xyz123": "application/octet-stream"]
        for (name, mime) in expected {
            t.write(Data("y".utf8), to: name)
            let got = Self.response("clearview://project/\(name)", t.url)
            #expect(got == .file(data: Data("y".utf8), mimeType: mime), "clause 3.2: expected \(name) as \(mime), got \(got)")
        }
    }
}
