import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: front matter")
struct FrontMatterTests {
    /// The tags of `#document`'s children, in order.
    static func childTags(_ rig: PageRig) async throws -> [String] {
        try await rig.value("return [...document.getElementById('document').children].map(e => e.tagName)", as: [String].self)
    }

    /// `[name, value]` for each `dt` of the front matter block's `dl`, with the `dd` that follows it.
    static func fields(_ rig: PageRig) async throws -> [[String]] {
        try await rig.value("""
            const dl = document.querySelector('#document > .md-front-matter dl');
            if (!dl) return null;
            return [...dl.querySelectorAll('dt')].map(dt => [dt.textContent, dt.nextElementSibling && dt.nextElementSibling.tagName === 'DD' ? dt.nextElementSibling.textContent : '<no dd>']);
            """, as: [[String]]?.self) ?? []
    }

    static func blockCount(_ rig: PageRig) async throws -> Int {
        try await rig.value("return document.querySelectorAll('#document .md-front-matter').length", as: Int.self)
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: front matter shows as the first child, a div with a dl of names and values, then the rest", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func blockFirst() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nkind: add\nticket: CV-7\n---\n\n# Title")
        let tags = try await Self.childTags(rig)
        #expect(tags == ["DIV", "H1"], "clause 1.11: expected top-level elements [DIV, H1], got \(tags)")
        let classes = try await rig.value("return [...document.getElementById('document').children[0].classList]", as: [String].self)
        #expect(classes.contains("md-front-matter") && classes.contains("md-raw"), "clause 1.11: expected the first child's classes to include md-raw and md-front-matter, got \(classes)")
        let dls = try await rig.value("return document.getElementById('document').children[0].querySelectorAll('dl').length", as: Int.self)
        #expect(dls == 1, "clause 1.11: expected one dl in the block, got \(dls)")
        let dts = try await rig.value("return [...document.querySelectorAll('#document > .md-front-matter dt')].map(e => e.textContent)", as: [String].self)
        #expect(dts == ["kind", "ticket"], "clause 1.11: expected dt texts [kind, ticket], got \(dts)")
        let dds = try await rig.value("return [...document.querySelectorAll('#document > .md-front-matter dd')].map(e => e.textContent)", as: [String].self)
        #expect(dds == ["add", "CV-7"], "clause 1.11: expected dd texts [add, CV-7], got \(dds)")
        let fields = try await Self.fields(rig)
        #expect(fields == [["kind", "add"], ["ticket", "CV-7"]], "clause 1.11: expected each dd right after its dt, got \(fields)")
        let h1 = try await rig.value("return document.getElementById('document').children[1].textContent", as: String.self)
        #expect(h1 == "Title", "clause 1.11: expected the second child's text \"Title\", got \"\(h1)\"")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a nested value keeps its lines in the dd after the dt", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func nestedValue() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nclear: 0.3\nowners:\n  spec: \"@a\"\n  product: \"@b\"\n---")
        let owners = try await rig.value("""
            const dt = [...document.querySelectorAll('#document .md-front-matter dt')].find(e => e.textContent === 'owners');
            if (!dt) return null;
            const dd = dt.nextElementSibling;
            return dd && dd.tagName === 'DD' ? dd.textContent : null;
            """, as: String?.self)
        let expected = "spec: \"@a\"\nproduct: \"@b\""
        #expect(owners == expected, "clause 1.11: expected the dd after the dt \"owners\" to hold \(expected.debugDescription), got \(String(describing: owners))")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: without a closing line, or with a space before the first ---, there is no block and the first child is an hr", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func notFrontMatter() async throws {
        let rig = await PageRig.make()
        for text in ["---\nno end", " ---\na: 1\n---"] {
            await rig.show(text)
            let count = try await Self.blockCount(rig)
            #expect(count == 0, "clause 1.11: expected no md-front-matter element for \(text.debugDescription), got \(count)")
            let first = try await rig.value("return document.getElementById('document').firstElementChild ? document.getElementById('document').firstElementChild.tagName : null", as: String?.self)
            #expect(first == "HR", "clause 1.11: expected the first child to be an hr for \(text.debugDescription), got \(String(describing: first))")
        }
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: selecting all of #document selects the names, values and the rest", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func selectable() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nkind: add\n---\n\nWhy")
        let selected = try await rig.value("""
            const s = getSelection(); s.removeAllRanges();
            const r = document.createRange(); r.selectNodeContents(document.getElementById('document')); s.addRange(r);
            return s.toString();
            """, as: String.self)
        for word in ["kind", "add", "Why"] {
            #expect(selected.contains(word), "clause 1.11: expected the selection to contain \"\(word)\", got \(selected.debugDescription)")
        }
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: must not, the front matter's lines are not shown as Markdown or as source", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func notShownAsMarkdownOrSource() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nkind: add\nticket: CV-7\n---\n\nWhy")
        let outside = try await rig.value("""
            return [...document.getElementById('document').children].filter(e => !e.classList.contains('md-front-matter')).map(e => e.tagName);
            """, as: [String].self)
        #expect(outside == ["P"], "clause 1.11: expected only the paragraph outside the block (no hr, no heading), got \(outside)")
        let inside = try await rig.value("return document.querySelectorAll('#document .md-front-matter hr, #document .md-front-matter h1, #document .md-front-matter h2').length", as: Int.self)
        #expect(inside == 0, "clause 1.11: expected no rule or heading in the block, got \(inside)")
        let shown = try await rig.value("""
            const s = getSelection(); s.removeAllRanges();
            const r = document.createRange(); r.selectNodeContents(document.getElementById('document')); s.addRange(r);
            return {selection: s.toString(), inner: document.getElementById('document').innerText};
            """, as: [String: String].self)
        let raw = try await rig.value("const b = document.querySelector('#document > .md-front-matter'); return b ? b.getAttribute('data-raw') : null", as: String?.self)
        #expect(raw != nil && raw!.contains("kind: add") && raw!.contains("ticket: CV-7"), "clause 1.11: expected the block's data-raw attribute to keep the source (containing \"kind: add\" and \"ticket: CV-7\"), got \(String(describing: raw))")
        for (where_, text) in shown {
            #expect(!text.contains("---"), "clause 1.11: expected the source's --- lines not to show (\(where_)), got \(text.debugDescription)")
            #expect(!text.contains("kind: add") && !text.contains("ticket: CV-7"), "clause 1.11: expected the source lines not to show (\(where_)), got \(text.debugDescription)")
        }
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a closing ... line, and spaces or tabs after either line, still make front matter", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func closersAndTrailingSpaces() async throws {
        let rig = await PageRig.make()
        let cases: [(String, String)] = [
            ("---\na: 1\n...\n\nBody", "closing ..."),
            ("--- \t\na: 1\n---\t \n\nBody", "spaces and tabs after ---"),
            ("---\na: 1\n... \t\n\nBody", "spaces and tabs after ..."),
        ]
        for (text, label) in cases {
            await rig.show(text)
            let tags = try await Self.childTags(rig)
            #expect(tags == ["DIV", "P"], "clause 1.11: expected [DIV, P] for \(label) \(text.debugDescription), got \(tags)")
            let fields = try await Self.fields(rig)
            #expect(fields == [["a", "1"]], "clause 1.11: expected the field a: 1 for \(label), got \(fields)")
        }
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: text before the first --- line, or anything after a --- or ... line, is not front matter", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func edgesThatAreNotFrontMatter() async throws {
        let rig = await PageRig.make()
        let cases = ["text\n---\na: 1\n---", "---x\na: 1\n---", "---\na: 1\n--- x", "---\na: 1\n...x", "\n---\na: 1\n---", "----\na: 1\n----"]
        for text in cases {
            await rig.show(text)
            let count = try await Self.blockCount(rig)
            #expect(count == 0, "clause 1.11: expected no md-front-matter element for \(text.debugDescription), got \(count)")
        }
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: the third Example, lines of a list, and a value trimmed of spaces and tabs", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func exampleListAndTrim() async throws {
        let rig = await PageRig.make()
        await rig.show("---\ntags:\n  - draft\n  - notes\n---")
        let tags = try await Self.fields(rig)
        #expect(tags == [["tags", "- draft\n- notes"]], "clause 1.11: expected one field tags with the value \"- draft\\n- notes\", got \(tags)")
        await rig.show("---\ntitle:   Spaced out  \t\n---")
        let title = try await Self.fields(rig)
        #expect(title == [["title", "Spaced out"]], "clause 1.11: expected the field title with the value \"Spaced out\", got \(title)")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: the fourth Example, a comment, a blank line, key:value, and a lone - line are entries or passed over", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func exampleOtherLines() async throws {
        let rig = await PageRig.make()
        await rig.show("---\n# a comment\nurl: https://x\n\nkey:value\n---")
        let first = try await Self.fields(rig)
        let expectedFirst = [["", "# a comment"], ["url", "https://x"], ["", "key:value"]]
        #expect(first == expectedFirst, "clause 1.11: expected the entries \(expectedFirst), got \(first)")
        await rig.show("---\n- x\n---")
        let second = try await Self.fields(rig)
        #expect(second == [["", "- x"]], "clause 1.11: expected one entry with an empty name and the value \"- x\", got \(second)")
    }

    /// Shows `lines` between `---` lines and checks the entries the page lists against the clause's expected ones.
    static func check(_ rig: PageRig, _ lines: [String], _ expected: [[String]], _ what: String) async throws {
        await rig.show((["---"] + lines + ["---", "", "Rest"]).joined(separator: "\n"))
        let got = try await fields(rig)
        #expect(got == expected, "clause 1.11: \(what): for \(lines.debugDescription) expected \(expected), got \(got)")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a line starts a field when its first : has a space, a tab or the line's end after it; the name is the text before", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingFieldStart() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["a: b"], [["a", "b"]], "a space after the colon")
        try await Self.check(rig, ["a:\tb"], [["a", "b"]], "a tab after the colon")
        try await Self.check(rig, ["a:"], [["a", ""]], "the line's end after the colon")
        try await Self.check(rig, ["a:b: c"], [["a:b", "c"]], "the first colon that has a space after it")
        try await Self.check(rig, ["see http://x/y"], [["", "see http://x/y"]], "no colon with a space, tab or end after it")
        try await Self.check(rig, ["a:b"], [["", "a:b"]], "a colon with a letter after it")
        try await Self.check(rig, ["plain words"], [["", "plain words"]], "no colon at all")
        try await Self.check(rig, ["a: b: c"], [["a", "b: c"]], "later colons stay in the value")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a line starting with # or - starts no field, even with a colon and a space in it", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingHashAndDashStartNoField() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["# a: b"], [["", "# a: b"]], "a # line")
        try await Self.check(rig, ["- a: b"], [["", "- a: b"]], "a - line with no entry before it")
        try await Self.check(rig, ["k: v", "# a: b"], [["k", "v"], ["", "# a: b"]], "a # line after a field")
        try await Self.check(rig, ["k: v", "- a: b"], [["k", "v\n- a: b"]], "a - line after a field adds to it")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a line starting with a space, a tab or - adds a line to the entry before it, even with a colon and a space in it", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingAddedLines() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["k:", " a: b"], [["k", "a: b"]], "a line indented by a space")
        try await Self.check(rig, ["k:", "\ta"], [["k", "a"]], "a line indented by a tab")
        try await Self.check(rig, ["k:", "- a", "- b"], [["k", "- a\n- b"]], "- lines (no indent to lose)")
        try await Self.check(rig, ["k: v", "  w"], [["k", "v\nw"]], "a line added to a field with a value")
        try await Self.check(rig, ["# c", "  w"], [["", "# c\nw"]], "a line added to an entry with an empty name")
        try await Self.check(rig, ["a: 1", "  x", "b: 2", "  y"], [["a", "1\nx"], ["b", "2\ny"]], "each entry takes only the lines after it")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: added lines lose the indent they all share, no more", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingSharedIndent() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["k:", "    a", "  b"], [["k", "  a\nb"]], "indents of 4 and 2")
        try await Self.check(rig, ["k:", "  a", "    b", "  c"], [["k", "a\n  b\nc"]], "indents of 2, 4 and 2")
        try await Self.check(rig, ["k:", "   a", "   b"], [["k", "a\nb"]], "an indent of 3 on each")
        try await Self.check(rig, ["k:", "- a", "  b"], [["k", "- a\n  b"]], "a - line shares no indent with an indented one")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: an empty value with lines added is just those lines", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingEmptyValueWithLines() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["k:", "  a", "  b"], [["k", "a\nb"]], "no empty first line in the value")
        try await Self.check(rig, ["k:  \t", "  a"], [["k", "a"]], "a value of only spaces and tabs counts as empty")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a blank line is passed over, among fields and among added lines", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingBlankLines() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["a: 1", "", "b: 2"], [["a", "1"], ["b", "2"]], "a blank line between fields")
        try await Self.check(rig, ["", "", "a: 1", ""], [["a", "1"]], "blank lines at the ends")
        try await Self.check(rig, ["k:", "  x", "", "  y"], [["k", "x\ny"]], "a blank line between added lines")
        try await Self.check(rig, ["a: 1", "", "  x"], [["a", "1\nx"]], "an added line after a blank line goes to the entry before")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: any other line is an entry of its own with an empty name", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingOtherLines() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["a: 1", "# note", "b: 2"], [["a", "1"], ["", "# note"], ["b", "2"]], "a # comment between fields")
        try await Self.check(rig, ["plain words", "a: 1"], [["", "plain words"], ["a", "1"]], "a plain line before a field")
        try await Self.check(rig, ["- x", "- y"], [["", "- x\n- y"]], "- lines with no field before them: the first is an entry, the next adds to it")
        try await Self.check(rig, ["a: 1", "b:c", "d: 2"], [["a", "1"], ["", "b:c"], ["d", "2"]], "a line with a colon and no space after it")
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: a value is trimmed of spaces and tabs only, so other white space stays", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func listingTrimsSpacesAndTabsOnly() async throws {
        let rig = await PageRig.make()
        try await Self.check(rig, ["a: \t x \t "], [["a", "x"]], "spaces and tabs at both ends")
        try await Self.check(rig, ["a: \u{00A0}x\u{00A0}"], [["a", "\u{00A0}x\u{00A0}"]], "no-break spaces at both ends")
        try await Self.check(rig, ["a: \u{2003}x\u{000C}"], [["a", "\u{2003}x\u{000C}"]], "an em space and a form feed at the ends")
        try await Self.check(rig, ["a:  x  y  "], [["a", "x  y"]], "spaces inside the value stay")
        try await Self.check(rig, ["# c \t"], [["", "# c"]], "an entry with an empty name is trimmed too")
    }

    // clear-clause: markdown-view#1.11
    @Test("markdown-view#1.11: the listing oracle gives its own entries for a fixed set of lines", .timeLimit(.minutes(1)))
    func listingOracleSelfCheck() {
        let got = FrontMatterListOracle.entries(of: ["# a comment", "url: https://x", "", "key:value", "tags:", "  - a", "    - b"]).map { [$0.name, $0.value] }
        let expected = [["", "# a comment"], ["url", "https://x"], ["", "key:value"], ["tags", "- a\n  - b"]]
        #expect(got == expected, "instrument fault: expected the oracle to give \(expected), got \(got)")
    }

    /// The lines between the front matter's marker lines: fields (some with empty values, padded with spaces and
    /// tabs), runs of added lines (indented, or `-` lines), blank lines and other lines. One indent unit (spaces or
    /// tabs) is used throughout, so "the indent they all share" is the same in every reading.
    static func generatedLines(_ rng: inout SplitMix64) -> [String] {
        let names = ["kind", "ticket", "tier", "clear", "spec", "units", "time", "setup", "run", "visible", "owners", "tags"]
        let values = ["add", "CV-7", "3", "0.3", "markdown-view", "false", "none", "alpha beta", "x-y-z", "42", "\"@a\"", "a: b", "https://x/y"]
        let words = ["alpha", "beta gamma", "sub: val", "- item", "# note", "x:y", "one two three", "\"@b\""]
        let others = ["# a comment", "key:value", "plain words", "see http://x/y", "# k: v"]
        let pad = ["", " ", "  ", "\t", " \t"]
        let unit = Bool.random(using: &rng) ? " " : "\t"
        let pool = names.shuffled(using: &rng)
        var next = 0
        var lines: [String] = []
        var hasEntry = false
        for _ in 0..<Int.random(in: 1...8, using: &rng) {
            let roll = Int.random(in: 0..<10, using: &rng)
            if roll < 4 {
                let value = Bool.random(using: &rng) ? "" : values.randomElement(using: &rng)!
                let gap = value.isEmpty ? pad.randomElement(using: &rng)! : [" ", "  ", "\t", " \t"].randomElement(using: &rng)!
                lines.append("\(pool[next]):\(gap)\(value)\(pad.randomElement(using: &rng)!)")
                next += 1; hasEntry = true
            } else if roll < 6 {
                if !hasEntry || Bool.random(using: &rng) {
                    // `-` lines; with no entry before, the first is an entry of its own.
                    lines += (0..<Int.random(in: 1...3, using: &rng)).map { _ in "- " + words.randomElement(using: &rng)! }
                    hasEntry = true
                } else {
                    let base = String(repeating: unit, count: Int.random(in: 1...3, using: &rng))
                    for i in 0..<Int.random(in: 1...3, using: &rng) {
                        let extra = i > 0 && Bool.random(using: &rng) ? String(repeating: unit, count: 2) : ""
                        lines.append(base + extra + words.randomElement(using: &rng)!)
                    }
                }
            } else if roll < 8 {
                lines.append("")
            } else {
                lines.append(others.randomElement(using: &rng)!)
                hasEntry = true
            }
        }
        if !hasEntry { lines.append("\(pool[next]): \(values[0])") }
        return lines
    }

    // clear-clause: markdown-view#1.11
    // clear-needs: display
    @Test("markdown-view#1.11: property, generated front matter lists its entries as the listing rule says and the rest follows", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func generatedFrontMatter() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let closers = ["---", "...", "--- ", "---\t", "... \t"]
        let rig = await PageRig.make()
        for round in 0..<120 {
            let lines = Self.generatedLines(&rng)
            let opener = ["---", "--- ", "---\t"].randomElement(using: &rng)!
            let closer = closers.randomElement(using: &rng)!
            let text = ([opener] + lines + [closer]).joined(separator: "\n") + "\n\n# Heading\n\nBody text"
            await rig.show(text)
            let tags = try await Self.childTags(rig)
            let fields = try await Self.fields(rig)
            let expected = FrontMatterListOracle.entries(of: lines).map { [$0.name, $0.value] }
            #expect(tags == ["DIV", "H1", "P"], "clause 1.11 (seed \(seed), round \(round)): for \(text.debugDescription) expected [DIV, H1, P], got \(tags)")
            #expect(fields == expected, "clause 1.11 (seed \(seed), round \(round)): for \(text.debugDescription) expected fields \(expected), got \(fields)")
        }
    }
}
