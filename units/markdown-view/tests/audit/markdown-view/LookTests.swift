import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: look")
struct LookTests {
    /// Reads computed colours; first reads a reference element with a known colour (instrument check).
    static func instrumentCheck(_ rig: PageRig) async throws {
        let ref = try await rig.value("""
            const d = document.createElement('div'); d.id = 'cv-ref'; d.style.color = 'rgb(1, 2, 3)'; document.body.appendChild(d);
            const c = getComputedStyle(d).color; d.remove(); return c;
            """, as: String.self)
        try #require(ref == "rgb(1, 2, 3)", "instrument fault: reference colour read back as \(ref)")
    }

    struct Colours: Decodable, Equatable { let text: String; let background: String; let link: String }

    static func colours(_ rig: PageRig) async throws -> Colours {
        try await rig.value("""
            const b = getComputedStyle(document.body);
            const a = document.querySelector('#document a');
            return {text: b.color, background: b.backgroundColor, link: getComputedStyle(a).color};
            """, as: Colours.self)
    }

    // clear-clause: markdown-view#2.1
    // clear-needs: display
    @Test("markdown-view#2.1: layout of #document", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func layout() async throws {
        let rig = await PageRig.make()
        await rig.show("text")
        let style = try await rig.value("""
            const s = getComputedStyle(document.getElementById('document'));
            return {fontSize: s.fontSize, lineHeight: s.lineHeight, maxWidth: s.maxWidth, top: s.paddingTop, left: s.paddingLeft, right: s.paddingRight};
            """, as: [String: String].self)
        let expected = ["fontSize": "15px", "lineHeight": "24px", "maxWidth": "880px", "top": "16px", "left": "28px", "right": "28px"]
        #expect(style == expected, "clause 2.1: expected computed style \(expected), got \(style)")
        let family = try await rig.value("return getComputedStyle(document.getElementById('document')).fontFamily", as: String.self)
        #expect(family.hasPrefix("-apple-system"), "clause 2.1: expected font-family starting with \"-apple-system\", got \"\(family)\"")
    }

    // clear-clause: markdown-view#2.1
    // clear-needs: display
    @Test("markdown-view#2.1: in a 1600 px web view the column is 880 px wide and starts 360 px from the left", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func centredColumn() async throws {
        let rig = await PageRig.make()
        rig.page.webView.frame = CGRect(x: 0, y: 0, width: 1600, height: 800)
        await rig.show("text")
        await pause(200)
        let m = try await rig.value("""
            const r = document.getElementById('document').getBoundingClientRect();
            return {left: r.left, width: r.width, viewport: window.innerWidth};
            """, as: [String: Double].self)
        try #require(abs((m["viewport"] ?? 0) - 1600) <= 1, "instrument fault: viewport is \(m["viewport"] ?? 0) px wide, expected the 1600 px frame")
        #expect(abs((m["width"] ?? 0) - 880) <= 0.5, "clause 2.1: expected bounding box width 880, got \(m["width"] ?? -1)")
        #expect(abs((m["left"] ?? 0) - 360) <= 0.5, "clause 2.1: expected bounding box left 360, got \(m["left"] ?? -1)")
    }

    // clear-clause: markdown-view#2.5
    // clear-needs: display
    @Test("markdown-view#2.5: the web view in light appearance has the light colours", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func lightAppearanceColours() async throws {
        let rig = await PageRig.make()
        rig.page.webView.appearance = NSAppearance(named: .aqua)
        await rig.show("text [link](https://example.com)")
        try await Self.instrumentCheck(rig)
        let expected = Colours(text: "rgb(31, 35, 40)", background: "rgb(255, 255, 255)", link: "rgb(9, 105, 218)")
        var got = try await Self.colours(rig)
        _ = await waitFor("2.5", "light colours to apply", timeout: 3) { got = (try? await Self.colours(rig)) ?? got; return got == expected }
        #expect(got == expected, "clause 2.5: expected light colours \(expected), got \(got)")
    }

    // clear-clause: markdown-view#2.5
    // clear-needs: display
    @Test("markdown-view#2.5: the web view in dark appearance has the dark colours, and back to light", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func darkAppearanceColours() async throws {
        let rig = await PageRig.make()
        rig.page.webView.appearance = NSAppearance(named: .aqua)
        await rig.show("text [link](https://example.com)")
        try await Self.instrumentCheck(rig)
        rig.page.webView.appearance = NSAppearance(named: .darkAqua)
        let dark = Colours(text: "rgb(230, 237, 243)", background: "rgb(30, 30, 30)", link: "rgb(68, 147, 248)")
        var got = try await Self.colours(rig)
        _ = await waitFor("2.5", "dark colours to apply", timeout: 3) { got = (try? await Self.colours(rig)) ?? got; return got == dark }
        #expect(got == dark, "clause 2.5: expected dark colours \(dark), got \(got)")
        rig.page.webView.appearance = NSAppearance(named: .aqua)
        let light = Colours(text: "rgb(31, 35, 40)", background: "rgb(255, 255, 255)", link: "rgb(9, 105, 218)")
        _ = await waitFor("2.5", "light colours to return", timeout: 3) { got = (try? await Self.colours(rig)) ?? got; return got == light }
        #expect(got == light, "clause 2.5: expected light colours again \(light), got \(got)")
    }

    // clear-clause: markdown-view#2.5
    // clear-needs: display
    @Test("markdown-view#2.5: a web view without its own appearance follows its window's, and changes with it", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func windowAppearance() async throws {
        let rig = await PageRig.make()
        let web = rig.page.webView
        let window = AuditWindows.make(CGRect(x: 0, y: 0, width: 1200, height: 800))
        defer { window.close() }
        window.contentView = web
        try #require(web.appearance == nil, "instrument fault: the web view has its own appearance \(String(describing: web.appearance))")
        window.appearance = NSAppearance(named: .darkAqua)
        await rig.show("text [link](https://example.com)")
        try await Self.instrumentCheck(rig)
        let dark = Colours(text: "rgb(230, 237, 243)", background: "rgb(30, 30, 30)", link: "rgb(68, 147, 248)")
        var got = try await Self.colours(rig)
        _ = await waitFor("2.5", "dark colours to apply from the window's appearance", timeout: 5) { got = (try? await Self.colours(rig)) ?? got; return got == dark }
        #expect(got == dark, "clause 2.5: expected dark colours \(dark) in a dark window, got \(got)")
        window.appearance = NSAppearance(named: .aqua)
        let light = Colours(text: "rgb(31, 35, 40)", background: "rgb(255, 255, 255)", link: "rgb(9, 105, 218)")
        _ = await waitFor("2.5", "light colours to return after the window's appearance changed", timeout: 5) { got = (try? await Self.colours(rig)) ?? got; return got == light }
        #expect(got == light, "clause 2.5: expected light colours \(light) after the window became light, got \(got)")
    }

    // clear-clause: markdown-view#2.3
    // clear-needs: display
    @Test("markdown-view#2.3: swift code gets syntax highlights and keeps its text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func swiftHighlights() async throws {
        let rig = await PageRig.make()
        await rig.show("```swift\nlet x = 1\n```")
        let h = await rig.highlights()
        #expect(h["syntax-keyword"]?.contains("let") == true, "clause 2.3: expected syntax-keyword to hold a range \"let\", got \(h)")
        #expect(h["syntax-number"]?.contains("1") == true, "clause 2.3: expected syntax-number to hold a range \"1\", got \(h)")
        let text = try await rig.value("return document.querySelector('#document pre').textContent", as: String.self)
        #expect(text == "let x = 1", "clause 2.3: expected pre text \"let x = 1\", got \(text.debugDescription)")
    }

    // clear-clause: markdown-view#2.3
    // clear-needs: display
    @Test("markdown-view#2.3: code without a known language stays uncoloured", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func uncolouredCode() async throws {
        let rig = await PageRig.make()
        for text in ["```\nlet x = 1\n```", "```nosuchlanguage\nlet x = 1\n```"] {
            await rig.show(text)
            let h = await rig.highlights()
            #expect(h.values.allSatisfy { $0.isEmpty }, "clause 2.3: expected no syntax highlight ranges for \(text.debugDescription), got \(h)")
            let pre = try await rig.value("return document.querySelector('#document pre').textContent", as: String.self)
            #expect(pre == "let x = 1", "clause 2.3: expected pre text \"let x = 1\" for \(text.debugDescription), got \(pre.debugDescription)")
        }
    }

    // clear-clause: markdown-view#2.3
    // clear-needs: display
    @Test("markdown-view#2.3: highlights are cleared when another document is shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func highlightsCleared() async throws {
        let rig = await PageRig.make()
        await rig.show("```swift\nlet x = 1\n```")
        let first = await rig.highlights()
        try #require(first.values.contains { !$0.isEmpty }, "instrument fault: no syntax highlight after showing swift code, got \(first)")
        await rig.show("plain")
        let h = await rig.highlights()
        #expect(h.values.allSatisfy { $0.isEmpty }, "clause 2.3: expected no syntax highlight ranges after showing \"plain\", got \(h)")
    }

    // clear-clause: markdown-view#2.3
    // clear-needs: display
    @Test("markdown-view#2.3: must not, property, coloured code keeps its text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func codeTextUnchanged() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let tokens = ["let", "var", "func", "if", "else", "return", "1", "42", "3.14", "x", "name", "foo()", "=", "+", "==", "{", "}", "(", ")", "\"str\"", "// note", "true", "nil", "struct", "class"]
        let rig = await PageRig.make()
        for round in 0..<100 {
            let lines = (0..<Int.random(in: 1...5, using: &rng)).map { _ in
                (0..<Int.random(in: 1...6, using: &rng)).map { _ in tokens.randomElement(using: &rng)! }.joined(separator: " ")
            }
            let code = lines.joined(separator: "\n")
            await rig.show("```swift\n\(code)\n```")
            let text = try await rig.value("return document.querySelector('#document pre').textContent", as: String.self)
            #expect(text == code, "clause 2.3 (seed \(seed), round \(round)): expected code text \(code.debugDescription), got \(text.debugDescription)")
        }
    }
}
