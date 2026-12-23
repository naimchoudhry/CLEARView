import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import MarkdownViewContract
import ProjectFilesContract

// Requirement 5: the page of a file that isn't a Markdown file (5.17), through the entry point's `textFileDocument`
// and `textFileLanguage`, and through the model.

private func pageLines(_ path: String, _ text: String) -> [String] {
    EvidenceFileDocumentOracle.lines(of: ViewerWindowUnit.textFileDocument(relativePath: path, text: text))
}

private func language(_ name: String, _ text: String = "x\n") -> String? {
    ViewerWindowUnit.textFileLanguage(name: name, text: text)
}

private func expectLanguage(_ name: String, _ text: String = "x\n", _ expected: String?, sourceLocation: SourceLocation = #_sourceLocation) {
    let actual = language(name, text)
    #expect(actual == expected, "clause 5.17: \(name) holding \(text.debugDescription): expected \(describe(expected)), got \(describe(actual))", sourceLocation: sourceLocation)
}

private let root = url("/tmp/P")
private let files = ["README.md", "NOTES.MD", "clear/models.yaml", "clear/bin/clear", "clear/rules.md", "clear/x.markdown"]

private func textDocument(_ path: String, _ text: String) -> MarkdownDocument {
    ViewerWindowUnit.textFileDocument(relativePath: path, text: text)
}

// MARK: the document

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: example, clear/models.yaml is its name, its path and its text in a yaml code block")
func textPageModelsExample() {
    let document = ViewerWindowUnit.textFileDocument(relativePath: "clear/models.yaml", text: "pin: exact\n")
    let expected = ["# models.yaml", "", "`clear/models.yaml`", "", "```yaml", "pin: exact", "```"]
    let actual = EvidenceFileDocumentOracle.lines(of: document)
    #expect(actual == expected, "clause 5.17: expected \(expected), got \(actual)")
    #expect(document.relativePath == "clear/models.yaml", "clause 5.17: expected the path clear/models.yaml, got \(document.relativePath)")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: example, the languages of clear/bin/clear, run, VERSION, todo.json and x.YAML, and fences of five")
func textPageLanguageExample() {
    expectLanguage("clear", "#!/usr/bin/env python3\nimport sys\n", "python")
    expectLanguage("run", "#!/bin/zsh\necho\n", "bash")
    expectLanguage("VERSION", "clear: 0.8\n", nil)
    expectLanguage("todo.json", "{}\n", "json")
    expectLanguage("x.YAML", "a: 1\n", "yaml")
    let lines = pageLines("clear/x.yaml", "````\n")
    let expected = ["# x.yaml", "", "`clear/x.yaml`", "", "`````yaml", "````", "`````"]
    #expect(lines == expected, "clause 5.17: expected \(expected), got \(lines)")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: a file of no known language has a code block with no language")
func textPageNoLanguageBlock() {
    let lines = pageLines("clear/VERSION", "clear: 0.8\n")
    let expected = ["# VERSION", "", "`clear/VERSION`", "", "```", "clear: 0.8", "```"]
    #expect(lines == expected, "clause 5.17: expected \(expected), got \(lines)")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: must not show the text as Markdown or change a line: Markdown, HTML, blank lines, tabs and trailing spaces stay in the block")
func textPageKeepsLines() {
    let text = "# not a heading\n\n**not bold**\n<b>x</b>\n\ttab \n  two spaces  \n\n~~~\n```\n[a](b.md)\n\nend"
    let lines = pageLines("clear/a.txt", text)
    let expected = ["# a.txt", "", "`clear/a.txt`", "", "````"] + EvidenceFileDocumentOracle.textLines(text) + ["````"]
    #expect(lines == expected, "clause 5.17: expected \(expected), got \(lines)")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: fences are longer than any run of backticks in the text, wherever it is, and never shorter than three")
func textPageFenceLengths() {
    for (text, count) in [("a\n", 3), ("`a``\n", 3), ("x ``` y\n", 4), ("a\n   ````\nb\n", 5), ("end``````", 7)] {
        let lines = pageLines("clear/f.json", text)
        let fence = String(repeating: "`", count: count)
        #expect(lines.count > 5 && lines[4] == fence + "json" && lines.last == fence,
                "clause 5.17: \(text.debugDescription): expected fences of \(count), got \(lines)")
    }
}

// MARK: the language

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: a name ending in .yaml or .yml is yaml, in any letter case")
func textLanguageYAML() {
    for name in ["a.yaml", "a.yml", "A.YML", "a.Yaml", "a.b.yaml"] { expectLanguage(name, "x\n", "yaml") }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: .json is json, .swift is swift, .py is python and .sh is bash, in any letter case")
func textLanguageByExtension() {
    for (name, expected) in [("a.json", "json"), ("a.JSON", "json"), ("a.swift", "swift"), ("a.SWIFT", "swift"),
                             ("a.py", "python"), ("a.PY", "python"), ("a.sh", "bash"), ("a.SH", "bash")] {
        expectLanguage(name, "x\n", expected)
    }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: a name with no extension is python when its first line starts with #! and names python")
func textLanguagePythonShebang() {
    for first in ["#!/usr/bin/env python3", "#!/usr/bin/python", "#!/usr/bin/env python", "#!/usr/local/bin/python3"] {
        expectLanguage("clear", first + "\npass\n", "python")
    }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: a name with no extension is bash when its first line starts with #! and names sh, bash or zsh")
func textLanguageShellShebang() {
    for first in ["#!/bin/sh", "#!/bin/bash", "#!/bin/zsh", "#!/usr/bin/env bash", "#!/usr/bin/env zsh", "#!/usr/bin/env sh"] {
        expectLanguage("run", first + "\necho\n", "bash")
    }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: no language without a known extension or a shebang on the first line")
func textLanguageNone() {
    expectLanguage("VERSION", "clear: 0.8\n", nil)
    expectLanguage("run", "", nil)
    expectLanguage("run", "# python\n", nil)
    expectLanguage("run", "\n#!/bin/sh\n", nil)
    expectLanguage("run", " #!/bin/sh\n", nil)
    expectLanguage("run", "#!/usr/bin/env ruby\n# python bash\n", nil)
    expectLanguage("notes.txt", "x\n", nil)
    expectLanguage("a.yamlx", "x\n", nil)
    expectLanguage("yaml", "a: 1\n", nil)
    expectLanguage("json", "{}\n", nil)
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: must not read a shebang in a file whose name has an extension")
func textLanguageShebangOnlyWithoutExtension() {
    expectLanguage("a.txt", "#!/usr/bin/env python3\n", nil)
    expectLanguage("a.cfg", "#!/bin/sh\n", nil)
    expectLanguage("a.sh", "#!/usr/bin/env python3\n", "bash")
    expectLanguage("a.py", "#!/bin/sh\n", "python")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: example, #!/usr/bin/fish names no language")
func textLanguageFish() {
    expectLanguage("run", "#!/usr/bin/fish\necho\n", nil)
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: example, #!python3 is python")
func textLanguageNoSpacePython() {
    expectLanguage("run", "#!python3\npass\n", "python")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: example, #!/bin/sh python is python")
func textLanguagePythonOverShell() {
    expectLanguage("run", "#!/bin/sh python\necho\n", "python")
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: a python word is one that starts with python, wherever it is among the words between spaces, tabs and /")
func textLanguagePythonWords() {
    for first in ["#!/usr/bin/env -S python3 -u", "#!/usr/bin/env\tpython3", "#!/usr/bin/python3.12", "#!/opt/python/bin/run",
                  "#! /usr/bin/env pythonw"] {
        expectLanguage("run", first + "\npass\n", "python")
    }
    for first in ["#!/usr/bin/ipython", "#!/usr/bin/env cpython"] {
        expectLanguage("run", first + "\npass\n", nil)
    }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: a shell word is exactly sh, bash or zsh among the words between spaces, tabs and /, not part of a word")
func textLanguageShellWords() {
    for first in ["#!/usr/bin/env -S bash -e", "#!/usr/bin/env\tzsh", "#! /bin/sh -e", "#!/bin/sh\t-x"] {
        expectLanguage("run", first + "\necho\n", "bash")
    }
    for first in ["#!/usr/bin/fish", "#!/bin/dash", "#!/bin/csh", "#!/bin/ksh", "#!/usr/bin/bash5", "#!/usr/bin/shx"] {
        expectLanguage("run", first + "\necho\n", nil)
    }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: the first line of a file with CRLF line ends stops at CR LF: #!/bin/sh before echo python3 is bash")
func textLanguageCRLF() {
    expectLanguage("run", "#!/bin/sh\r\necho python3\r\n", "bash")
}

/// What a Markdown renderer shows for one line, by Foundation's parser.
private func rendered(_ line: String) -> String {
    (try? AttributedString(markdown: line)).map { String($0.characters) } ?? "(not Markdown: \(line))"
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: the heading shows a name holding Markdown characters as it is, such as __init__.py and a*b*.yaml")
func textPageHeadingLiteral() {
    let reference = rendered("# __init__.py")
    #expect(reference == "init.py", "instrument fault: expected the unescaped heading to render as init.py, got \(reference)")
    for name in ["__init__.py", "a*b*.yaml", "_x_.json", "`x`.sh", "[a](b).txt", "~~x~~.yml", "a&amp;b.txt", "notes #"] {
        let heading = pageLines("clear/" + name, "x\n").first ?? ""
        let shown = rendered(heading)
        #expect(heading.hasPrefix("# ") && shown == name, "clause 5.17: expected a heading showing \(name), got \(heading.debugDescription), which shows \(shown.debugDescription)")
    }
}

// MARK: properties

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: property: each line is as it is in the file, the fences are longer than any backtick run, and the language follows the name and first line")
func textPageProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 517)
    let pieces = ["a", "b c", " ", "\t", "`", "``", "```", "````", "~~~", "#", "*x*", "<p>", "\\", "é", "日本", "😀", ":", "{}", "|"]
    let names = ["a.yaml", "b.yml", "c.json", "d.swift", "e.py", "f.sh", "g.txt", "VERSION", "clear", "run", "H.YAML", "i"]
    let shebangs = ["", "#!/usr/bin/env python3", "#!/usr/bin/python", "#!/bin/sh", "#!/bin/bash", "#!/bin/zsh",
                    "#!/usr/bin/env bash", "#!/usr/bin/env ruby", "#!/usr/bin/perl", "#!/usr/bin/fish", "#!/usr/bin/env -S python3",
                    "#!/usr/bin/env\tzsh", "#!/bin/dash", "#!/usr/bin/ipython",
                    "#!python3", "#!sh", "#!/bin/sh python", "#!/usr/bin/env python3 bash"]
    for iteration in 0..<200 {
        var lines = (0..<Int.random(in: 1...8, using: &rng)).map { _ in
            (0..<Int.random(in: 0...6, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
        }
        let shebang = shebangs.randomElement(using: &rng)!
        if !shebang.isEmpty { lines.insert(shebang, at: 0) }
        lines.append("last")
        let text = lines.joined(separator: "\n") + (Bool.random(using: &rng) ? "\n" : "")
        let name = names.randomElement(using: &rng)!
        let path = "clear/" + name
        let note = "\(seedNote(rng)) iteration \(iteration), \(name) holding \(text.debugDescription)"
        let expectedLanguage = TextFileOracle.language(name: name, text: text)
        let actualLanguage = language(name, text)
        #expect(actualLanguage == expectedLanguage, "clause 5.17: \(note): expected language \(describe(expectedLanguage)), got \(describe(actualLanguage))")
        let actual = pageLines(path, text)
        let fence = String(repeating: "`", count: max(3, EvidenceFileDocumentOracle.longestBacktickRun(text) + 1))
        guard actual.count >= 7 else {
            Issue.record("clause 5.17: \(note): expected a heading, a path and a code block, got \(actual)")
            continue
        }
        let shown = EvidenceFileDocumentOracle.shownText(actual[0])
        #expect(shown == "# " + name, "clause 5.17: \(note): expected the heading # \(name), got \(actual[0])")
        #expect(actual[2] == "`\(path)`" && actual[1].isEmpty && actual[3].isEmpty, "clause 5.17: \(note): expected the path \(path) between blank lines, got \(actual[0..<4])")
        let block = Array(actual[4...])
        let fenceLength = block[0].prefix { $0 == "`" }.count
        #expect(fenceLength >= fence.count, "clause 5.17: \(note): expected fences of at least \(fence.count), got \(block[0])")
        let opening = String(repeating: "`", count: fenceLength)
        #expect(block[0] == opening + (expectedLanguage ?? "") && block.last == opening,
                "clause 5.17: \(note): expected \(opening + (expectedLanguage ?? "")) … \(opening), got \(block[0]) … \(block.last ?? "")")
        let body = Array(block.dropFirst().dropLast())
        let expectedBody = EvidenceFileDocumentOracle.textLines(text)
        #expect(body == expectedBody, "clause 5.17: \(note): expected the lines \(expectedBody), got \(body)")
    }
}

// MARK: through the model

private func openedHarness() async -> Harness {
    let h = Harness()
    await h.openFolder(root, files: files)
    return h
}

private func expectShown(_ h: Harness, _ path: String, _ text: String, _ how: String, sourceLocation: SourceLocation = #_sourceLocation) {
    let expected = textDocument(path, text)
    let actual = h.selectedDocument()
    #expect(actual == expected, "clause 5.17: after \(how): expected the text page \(expected), got \(describe(h.model.detail))", sourceLocation: sourceLocation)
}

// clear-clause: viewer-window#5.17, viewer-window#5.10
@Test("viewer-window#5.17: selecting a listed file that isn't Markdown shows its text page")
func textPageSelected() async {
    let h = await openedHarness()
    for (path, text) in [("clear/models.yaml", "pin: exact\n"), ("clear/bin/clear", "#!/usr/bin/env python3\n# x\n")] {
        h.reader.gate.set(root.appendingPathComponent(path), .success(text))
        await h.model.select(path).value
        expectShown(h, path, text, "selecting \(path)")
    }
}

// clear-clause: viewer-window#5.17
@Test("viewer-window#5.17: must not show a Markdown file as a text page: README.md, NOTES.MD and x.markdown show their own text")
func textPageNotForMarkdown() async {
    let h = await openedHarness()
    for path in ["clear/rules.md", "NOTES.MD", "clear/x.markdown", "README.md"] {
        h.reader.gate.set(root.appendingPathComponent(path), .success("# own text of \(path)\n"))
        await h.model.select(path).value
        let expected = MarkdownDocument(text: "# own text of \(path)\n", relativePath: path)
        #expect(h.selectedDocument() == expected, "clause 5.17: \(path): expected its own text, got \(describe(h.model.detail))")
    }
}

// clear-clause: viewer-window#5.17, viewer-window#5.11
@Test("viewer-window#5.17: a link that leads to a file that isn't Markdown shows its text page")
func textPageFromLink() async {
    let h = await openedHarness()
    h.reader.gate.set(root.appendingPathComponent("clear/models.yaml"), .success("a: 1\n"))
    await h.model.openLinkedFile("clear/models.yaml").value
    expectShown(h, "clear/models.yaml", "a: 1\n", "openLinkedFile")
}

// clear-clause: viewer-window#5.17, viewer-window#10.3, viewer-window#10.4, viewer-window#10.5
@Test("viewer-window#5.17: a new tab, Open in New Tab and a tab made current again show the text page")
func textPageInTabs() async {
    let h = await openedHarness()
    let path = "clear/models.yaml"
    h.reader.gate.set(root.appendingPathComponent(path), .success("a: 1\n"))
    await h.model.openInNewTab(path).value
    expectShown(h, path, "a: 1\n", "openInNewTab")
    let textTab = h.model.currentTabID
    await h.model.newTab().value
    expectShown(h, path, "a: 1\n", "newTab")
    await h.model.select("README.md").value
    if let textTab {
        h.reader.gate.set(root.appendingPathComponent(path), .success("a: 2\n"))
        await h.model.selectTab(textTab).value
        expectShown(h, path, "a: 2\n", "selectTab")
    } else {
        Issue.record("clause 5.17: expected a current tab after openInNewTab, got none")
    }
}

// clear-clause: viewer-window#5.17, viewer-window#10.4
@Test("viewer-window#5.17: a double-click opens the text page in a new tab")
func textPageDoubleClick() async {
    let h = await openedHarness()
    let path = "clear/bin/clear"
    let text = "#!/bin/sh\necho\n"
    h.reader.gate.set(root.appendingPathComponent(path), .success(text))
    await h.model.select(path).value
    await h.model.openInNewTabFromDoubleClick(path).value
    expectShown(h, path, text, "openInNewTabFromDoubleClick")
}

// clear-clause: viewer-window#5.17, viewer-window#5.8
@Test("viewer-window#5.17: a shown text file is watched, and read and shown as a text page again when it changes")
func textPageWatched() async {
    let h = WatchHarness()
    await h.openFolder(root, files: files)
    let path = "clear/models.yaml"
    let file = root.appendingPathComponent(path)
    h.reader.gate.set(file, .success("a: 1\n"))
    await h.model.select(path).value
    #expect(h.model.detail == .document(textDocument(path, "a: 1\n")), "clause 5.17: expected the text page of a: 1, got \(describe(h.model.detail))")
    h.reader.gate.set(file, .success("a: 2\n"))
    await reportChange(h, file, clause: "5.17")
    let expected = ViewerDetail.document(textDocument(path, "a: 2\n"))
    _ = await waitUntil(clause: "5.17", "the changed file is shown as its text page") { h.model.detail == expected }
}

// clear-clause: viewer-window#5.17, viewer-window#12.6
@Test("viewer-window#5.17: opening a project search result in a file that isn't Markdown shows its text page")
func textPageFromSearchResult() async {
    let h = FullHarness()
    await h.openFolder(files: ["README.md", "clear/models.yaml"])
    await h.model.select("README.md").value
    await h.attachPageToCurrentTab(matches: 2, current: 0)
    let search = ProjectSearchQuery(text: "cat")
    let path = "clear/models.yaml"
    h.searcher.set(search, .success([h.result(path, lines: [(1, 1), (4, 1)])]))
    h.model.sidebarMode = .search
    await h.model.setProjectSearch(search).value
    let page = h.currentPage
    page.resetCalls()
    await h.model.openSearchResult(path, line: 4).value
    let expected = textDocument(path, "text of \(h.fileURL(path).path)")
    #expect(h.model.detail == .document(expected), "clause 5.17: expected the text page \(expected), got \(describe(h.model.detail))")
    let calls: [FakePage.Call] = [.show(expected), .find(findSearch("cat")), .selectMatch(1)]
    #expect(page.calls == calls, "clause 12.6: expected the page asked \(describe(calls)), got \(describe(page.calls))")
}

// MARK: the running app

// clear-clause: viewer-window#5.17
// clear-needs: app
@Test("viewer-window#5.17: in the running app, a YAML file and the command's script are shown in their colours",
      .disabled("NOT RUN: needs app: with CLEARView's own folder open, choose clear/models.yaml in the sidebar: the page shows the heading models.yaml, its path, and its text in YAML's colours. Choose clear/bin/clear: the script is shown in Python's colours. Neither page can be edited."))
func textPageColoursByHand() {}
