import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import MarkdownViewContract

// Clause 14.2: a folder's page as a Markdown document (`folderPageDocument`).

private func entry(_ name: String, folder: Bool = false, in parent: String, _ summary: String = "") -> ViewerFolderEntry {
    ViewerFolderEntry(name: name, relativePath: parent + "/" + name, isFolder: folder, summary: summary)
}

private func document(_ page: ViewerFolderPage) -> MarkdownDocument { ViewerWindowUnit.folderPageDocument(page) }

/// The text of a page of `p` holding one file `a.md` with this line.
private func textWithLine(_ line: String) -> String {
    document(ViewerFolderPage(relativePath: "p", purpose: nil, entries: [entry("a.md", in: "p", line)])).text
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: the page of specs with a file and a folder, each with its line, at specs/folder-page")
func pageDocumentExample() {
    let page = ViewerFolderPage(relativePath: "specs", purpose: nil,
                                entries: [entry("x.md", in: "specs", "Text here."), entry("b", folder: true, in: "specs", "Bee.")])
    let doc = document(page)
    let expected = "# specs\n\n## Files\n\n- [x.md](./x.md)\\\n  Text here.\n\n## Folders\n\n- [b/](./b/)\\\n  Bee.\n"
    #expect(doc.text == expected, "clause 14.2: expected \(expected.debugDescription), got \(doc.text.debugDescription)")
    #expect(doc.relativePath == "specs/folder-page", "clause 14.2: expected the path specs/folder-page, got \(doc.relativePath)")
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: what the folder is for is a paragraph after the heading, and an item with no line is a bare link")
func pageDocumentPurpose() {
    let page = ViewerFolderPage(relativePath: "docs", purpose: "What `x` is.", entries: [entry("a.md", in: "docs")])
    let expected = "# docs\n\nWhat `x` is.\n\n## Files\n\n- [a.md](./a.md)\n"
    let actual = document(page).text
    #expect(actual == expected, "clause 14.2: expected \(expected.debugDescription), got \(actual.debugDescription)")
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: a heading is left out of a page that holds no files or no folders")
func pageDocumentHeadingsLeftOut() {
    let onlyFolders = ViewerFolderPage(relativePath: "p", purpose: nil, entries: [entry("b", folder: true, in: "p")])
    #expect(document(onlyFolders).text == "# p\n\n## Folders\n\n- [b/](./b/)\n", "clause 14.2: only folders: got \(document(onlyFolders).text.debugDescription)")
    let empty = ViewerFolderPage(relativePath: "p", purpose: nil, entries: [])
    #expect(document(empty).text == "# p\n", "clause 14.2: nothing held: got \(document(empty).text.debugDescription)")
    let two = ViewerFolderPage(relativePath: "p", purpose: nil, entries: [entry("a.md", in: "p"), entry("b.md", in: "p", "B."), entry("c", folder: true, in: "p")])
    let expected = "# p\n\n## Files\n\n- [a.md](./a.md)\n- [b.md](./b.md)\\\n  B.\n\n## Folders\n\n- [c/](./c/)\n"
    #expect(document(two).text == expected, "clause 14.2: expected \(expected.debugDescription), got \(document(two).text.debugDescription)")
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: a name, a folder's name and a path are escaped in the text and percent-encoded in the address")
func pageDocumentEscapedNames() {
    let page = ViewerFolderPage(relativePath: "my <notes>", purpose: nil,
                                entries: [entry("a_b [1].md", in: "my <notes>"), entry("#x", folder: true, in: "my <notes>")])
    let text = document(page).text
    #expect(text.hasPrefix("# my \\<notes\\>\n"), "clause 14.2: expected the heading # my \\<notes\\>, got \(text.debugDescription)")
    #expect(text.contains("- [a\\_b \\[1\\].md](./a_b%20%5B1%5D.md)"), "clause 14.2: expected the item for a_b [1].md, got \(text.debugDescription)")
    #expect(text.contains("- [\\#x/](./%23x/)"), "clause 14.2: expected the item for the folder #x, got \(text.debugDescription)")
    #expect(document(page).relativePath == "my <notes>/folder-page", "clause 14.2: expected the path my <notes>/folder-page, got \(document(page).relativePath)")
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: a line keeps its code spans, escapes the rest, and escapes a start that would make a list or a heading")
func pageDocumentEscapedLines() {
    let cases: [(String, String)] = [("Use `a_b` and *c*.", "Use `a_b` and \\*c\\*."), ("1. First", "1\\. First"), ("- dash", "\\- dash"),
                                     ("Escaped \\` tick", "Escaped \\` tick"), ("+ plus", "\\+ plus"), ("= eq", "\\= eq"), ("2) paren", "2\\) paren"),
                                     ("12. twelve", "12\\. twelve"), ("# hash", "\\# hash"), ("> quote", "\\> quote"), ("A - b + c = d.", "A - b + c = d.")]
    for (line, escaped) in cases {
        let expected = "# p\n\n## Files\n\n- [a.md](./a.md)\\\n  \(escaped)\n"
        let actual = textWithLine(line)
        #expect(actual == expected, "clause 14.2: line \(line.debugDescription): expected \(expected.debugDescription), got \(actual.debugDescription)")
    }
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: a backslash goes before the : of http:// and https:// and the . of www. outside code spans, in a line, a purpose, a name and a path")
func pageDocumentBareAddresses() {
    let line = textWithLine("See https://example.com and www.example.com.")
    let expectedLine = "# p\n\n## Files\n\n- [a.md](./a.md)\\\n  See https\\://example.com and www\\.example.com.\n"
    #expect(line == expectedLine, "clause 14.2: expected \(expectedLine.debugDescription), got \(line.debugDescription)")
    let http = textWithLine("a http://x.io b")
    #expect(http.contains("a http\\://x.io b"), "clause 14.2: expected \"http\\://\" in the line, got \(http.debugDescription)")
    let code = textWithLine("Use `https://x.io` or `www.a.b` here")
    #expect(code.contains("Use `https://x.io` or `www.a.b` here"), "clause 14.2: expected the code spans left as they are, got \(code.debugDescription)")
    let page = ViewerFolderPage(relativePath: "www.docs", purpose: "Go to https://a.b now.", entries: [entry("www.site", folder: true, in: "www.docs")])
    let text = document(page).text
    #expect(text.hasPrefix("# www\\.docs\n\nGo to https\\://a.b now.\n"), "clause 14.2: expected the heading and the purpose escaped, got \(text.debugDescription)")
    #expect(text.contains("- [www\\.site/](./www.site/)"), "clause 14.2: expected the item - [www\\.site/](./www.site/), got \(text.debugDescription)")
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: Must not: a name, a path, a line or what the folder is for makes a link, an image, HTML, emphasis, a heading or a list, or ends a link's address")
func pageDocumentNothingInjected() {
    let page = ViewerFolderPage(relativePath: "p](http://evil)", purpose: "[click](http://x) <b>x</b> ![i](y.png) # not a heading",
                                entries: [entry("x](http://e.com).md", in: "p"), entry("a) b", folder: true, in: "p", "[l](u) *e* <i>h</i> ![m](n) - l")])
    let text = document(page).text
    let expected = PageDocumentOracle.text(page)
    #expect(text == expected, "clause 14.2: expected \(expected.debugDescription), got \(text.debugDescription)")
    #expect(text.contains("(./x%5D%28http%3A%2F%2Fe.com%29.md)"), "clause 14.2: expected the address of x](http://e.com).md to be percent-encoded, got \(text.debugDescription)")
    #expect(text.contains("(./a%29%20b/)"), "clause 14.2: expected the address of a) b to be percent-encoded, got \(text.debugDescription)")
}

// clear-clause: viewer-window#14.2
@Test("viewer-window#14.2: property: the page's text is the one the clause words give, for any names, lines and purpose")
func pageDocumentProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 142)
    let nameParts = ["a", "b", "x", "_", "[", "]", "*", "#", "<", ">", "&", "~", "|", "`", "\\", " ", "é", "-", ".", "1", "(", ")", "%", "!", "+", "=", "http://", "https://", "www.", "www", "http", ":"]
    let words = ["abc", "a_b", "*c*", "[x](y)", "<b>", "a&b", "~t~", "p|q", "#h", "`code`", "``a ` b``", "\\`", "1. x", "-", "+", "=", ".", ")", "42", "x\\y", "2)", "é", "http://x.io", "https://a.b/c", "www.site.com", "`http://c`", "xhttp://y", "see:", "www", "http:/", "ftp://z", "a.b.c"]
    func name(_ rng: inout SplitMix64) -> String {
        "n" + (0..<Int.random(in: 0...8, using: &rng)).map { _ in nameParts.randomElement(using: &rng)! }.joined()
    }
    func line(_ rng: inout SplitMix64) -> String {
        (0..<Int.random(in: 1...6, using: &rng)).map { _ in words.randomElement(using: &rng)! }.joined(separator: " ")
    }
    for round in 0..<200 {
        let path = Bool.random(using: &rng) ? name(&rng) : "d/" + name(&rng)
        var used = Set<String>()
        var entries: [ViewerFolderEntry] = []
        for isFolder in [false, true] {
            for _ in 0..<Int.random(in: 0...3, using: &rng) {
                let n = name(&rng)
                guard used.insert(n).inserted else { continue }
                entries.append(ViewerFolderEntry(name: n, relativePath: path + "/" + n, isFolder: isFolder, summary: Bool.random(using: &rng) ? "" : line(&rng)))
            }
        }
        let purpose: String? = Bool.random(using: &rng) ? nil : "P " + line(&rng)
        let page = ViewerFolderPage(relativePath: path, purpose: purpose, entries: entries)
        let expected = PageDocumentOracle.text(page)
        let actual = document(page)
        #expect(actual.text == expected, "clause 14.2: round \(round), page \(describe(page)): expected \(expected.debugDescription), got \(actual.text.debugDescription) \(seedNote(rng))")
        #expect(actual.relativePath == path + "/folder-page", "clause 14.2: round \(round): expected the path \(path)/folder-page, got \(actual.relativePath) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#14.2
// clear-needs: app
@Test("viewer-window#14.2: in the running app, a folder's page follows the zoom and Dark Mode, and ⌘F finds in it, as in a document",
      .disabled("NOT RUN: needs app: show a folder's page; zoom in and out (the toolbar's zoom buttons, ⌘+ and ⌘−): the page's text scales as a file's does; switch to Dark Mode and back: the page follows; press ⌘F and type a word from the page: its matches are highlighted and counted, and Find Next moves between them; click a name on the page: that file's or folder's page shows in the same tab with its sidebar row selected"))
func pageDocumentInApp() {}
