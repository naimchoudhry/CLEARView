import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: rendering")
struct RenderingTests {
    static let words = ["alpha", "beta", "gamma", "delta", "omega", "kiwi", "plum", "river", "stone", "cloud", "ember", "falcon"]

    // clear-clause: markdown-view#1.1
    // clear-needs: display
    @Test("markdown-view#1.1: heading and emphasised paragraph", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func headingAndParagraph() async throws {
        let rig = await PageRig.make()
        await rig.show("# Title\n\nSome *text*.")
        let tags = try await rig.value("return [...document.getElementById('document').children].map(e => e.tagName)", as: [String].self)
        #expect(tags == ["H1", "P"], "clause 1.1: expected top-level elements [H1, P], got \(tags)")
        let h1 = try await rig.value("return document.querySelector('#document h1').textContent", as: String.self)
        #expect(h1 == "Title", "clause 1.1: expected h1 text \"Title\", got \"\(h1)\"")
        let nodes = try await rig.value("return [...document.querySelector('#document p').childNodes].map(n => [n.nodeType === 3 ? '#text' : n.tagName, n.textContent])", as: [[String]].self)
        let expected = [["#text", "Some "], ["EM", "text"], ["#text", "."]]
        #expect(nodes == expected, "clause 1.1: expected p content \(expected), got \(nodes)")
    }

    // clear-clause: markdown-view#1.1
    // clear-needs: display
    @Test("markdown-view#1.1: table", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func table() async throws {
        let rig = await PageRig.make()
        await rig.show("| a | b |\n|---|---|\n| 1 | 2 |")
        let rows = try await rig.value("return [...document.querySelector('#document table').rows].map(r => [...r.cells].map(c => c.textContent))", as: [[String]].self)
        #expect(rows == [["a", "b"], ["1", "2"]], "clause 1.1: expected rows [[a,b],[1,2]], got \(rows)")
        let header = try await rig.value("return [...document.querySelector('#document table').rows[0].cells].map(c => c.tagName)", as: [String].self)
        #expect(header == ["TH", "TH"], "clause 1.1: expected header cells TH, TH, got \(header)")
    }

    // clear-clause: markdown-view#1.1
    // clear-needs: display
    @Test("markdown-view#1.1: fenced code block", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fencedCode() async throws {
        let rig = await PageRig.make()
        await rig.show("```swift\nlet x = 1\n```")
        let text = try await rig.value("return document.querySelector('#document pre').textContent", as: String.self)
        #expect(text == "let x = 1", "clause 1.1: expected pre text \"let x = 1\", got \(text.debugDescription)")
        let count = try await rig.value("return document.querySelectorAll('#document pre').length", as: Int.self)
        #expect(count == 1, "clause 1.1: expected one pre, got \(count)")
    }

    // clear-clause: markdown-view#1.1
    // clear-needs: display
    @Test("markdown-view#1.1: property, generated paragraphs show as one p with the same words", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func generatedParagraphs() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<100 {
            let n = Int.random(in: 1...8, using: &rng)
            let text = (0..<n).map { _ in Self.words.randomElement(using: &rng)! }.joined(separator: " ")
            await rig.show(text)
            let tags = try await rig.value("return [...document.getElementById('document').children].map(e => e.tagName)", as: [String].self)
            let got = try await rig.value("return document.getElementById('document').textContent.trim()", as: String.self)
            #expect(tags == ["P"] && got == text, "clause 1.1 (seed \(seed), round \(round)): expected one p with \"\(text)\", got \(tags) \"\(got)\"")
        }
    }

    // clear-clause: markdown-view#1.1
    // clear-needs: display
    @Test("markdown-view#1.1: fuzz, random Markdown never breaks the page", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fuzz() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let alphabet = Array("#*_`[]()<>!-|:\n \t\\&;\"'=~0123456789abc/.%{}$é✓") .map(String.init)
        let rig = await PageRig.make()
        for round in 0..<60 {
            let n = Int.random(in: 0...120, using: &rng)
            let text = (0..<n).map { _ in alphabet.randomElement(using: &rng)! }.joined()
            await rig.show(text, at: "docs/f\(round).md")
            let ok = try await rig.value("return !!document.getElementById('document') && document.querySelectorAll('#document script').length === 0", as: Bool.self)
            let location = await rig.location()
            #expect(ok, "clause 1.1 (seed \(seed), round \(round)): #document missing or holds a script for input \(text.debugDescription)")
            #expect(location == "clearview://project/", "clause web-content-safety#2.1 (seed \(seed), round \(round)): page left to \(location) for input \(text.debugDescription)")
        }
    }

    // clear-clause: markdown-view#1.2
    // clear-needs: display
    @Test("markdown-view#1.2: checkboxes are disabled and keep their state", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func checkboxes() async throws {
        let rig = await PageRig.make()
        await rig.show("- [x] done\n- [ ] todo")
        let boxes = try await rig.value("return [...document.querySelectorAll('#document input[type=checkbox]')].map(c => [c.disabled, c.checked])", as: [[Bool]].self)
        #expect(boxes == [[true, true], [true, false]], "clause 1.2: expected [[disabled,checked]] = [[true,true],[true,false]], got \(boxes)")
    }

    // clear-clause: markdown-view#1.2
    // clear-needs: display
    @Test("markdown-view#1.2: property, generated task lists keep their checked state, all disabled", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func generatedCheckboxes() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<100 {
            let states = (0..<Int.random(in: 1...6, using: &rng)).map { _ in Bool.random(using: &rng) }
            let text = states.enumerated().map { "- [\($1 ? "x" : " ")] item\($0)" }.joined(separator: "\n")
            await rig.show(text)
            let boxes = try await rig.value("return [...document.querySelectorAll('#document input[type=checkbox]')].map(c => [c.disabled, c.checked])", as: [[Bool]].self)
            let expected = states.map { [true, $0] }
            #expect(boxes == expected, "clause 1.2 (seed \(seed), round \(round)): for \(text.debugDescription) expected \(expected), got \(boxes)")
        }
    }

    // clear-clause: markdown-view#1.3
    // clear-needs: display
    @Test("markdown-view#1.3: content is not editable", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func notEditable() async throws {
        let rig = await PageRig.make()
        await rig.show("text")
        let editable = try await rig.value("return document.getElementById('document').isContentEditable", as: Bool.self)
        let mode = try await rig.value("return document.designMode", as: String.self)
        #expect(editable == false, "clause 1.3: expected isContentEditable false, got \(editable)")
        #expect(mode == "off", "clause 1.3: expected designMode \"off\", got \"\(mode)\"")
    }

    // clear-clause: markdown-view#1.3
    // clear-needs: display
    @Test("markdown-view#1.3: must not, raw HTML cannot make anything editable", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func rawEditable() async throws {
        let rig = await PageRig.make()
        await rig.show("<div contenteditable=\"true\">one</div>\n\n<p contenteditable>two</p>\n\n<span contenteditable=\"plaintext-only\">three</span>\n\nplain")
        let editable = try await rig.value("return [...document.querySelectorAll('#document *')].filter(e => e.isContentEditable).map(e => e.tagName)", as: [String].self)
        #expect(editable.isEmpty, "clause 1.3: expected no editable element in #document, got \(editable)")
        let mode = try await rig.value("return document.designMode", as: String.self)
        #expect(mode == "off", "clause 1.3: expected designMode \"off\", got \"\(mode)\"")
    }

    // clear-clause: markdown-view#1.4
    // clear-needs: display
    @Test("markdown-view#1.4: showing another document replaces the content and scrolls to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func replaceAndScroll() async throws {
        let rig = await PageRig.make()
        await rig.show((1...200).map { "Paragraph \($0)" }.joined(separator: "\n\n"))
        await rig.run("window.scrollTo(0, 2000);")
        await pause(100)
        let before = try await rig.value("return window.scrollY", as: Double.self)
        try #require(before > 0, "instrument fault: scrolling a 200-paragraph document did not move window.scrollY (got \(before))")
        await rig.show("# Next")
        let tags = try await rig.value("return [...document.getElementById('document').children].map(e => e.tagName + ':' + e.textContent)", as: [String].self)
        let y = try await rig.value("return window.scrollY", as: Double.self)
        #expect(tags == ["H1:Next"], "clause 1.4: expected #document to hold only [H1:Next], got \(tags)")
        #expect(y == 0, "clause 1.4: expected window.scrollY 0 after showing another document (was \(before)), got \(y)")
    }

    // clear-clause: markdown-view#1.5
    // clear-needs: display
    @Test("markdown-view#1.5: empty document gives an empty #document", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func emptyDocument() async throws {
        let rig = await PageRig.make()
        await rig.show("something first")
        await rig.show("")
        let count = try await rig.value("return document.getElementById('document').childNodes.length", as: Int.self)
        #expect(count == 0, "clause 1.5: expected 0 child nodes, got \(count)")
    }
}
