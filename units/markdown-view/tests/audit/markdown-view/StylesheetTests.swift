import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: stylesheet and syntax colours")
struct StylesheetTests {
    // clear-clause: markdown-view#2.1
    // clear-needs: display
    @Test("markdown-view#2.1: bottom padding, minimum height and heading size in a 500 px tall view", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func bottomPaddingAndHeight() async throws {
        let rig = await PageRig.make()
        rig.page.webView.frame = CGRect(x: 0, y: 0, width: 1200, height: 500)
        await rig.show("text")
        await pause(200)
        let m = try await rig.value("""
            const e = document.getElementById('document');
            return {padding: getComputedStyle(e).paddingBottom, height: e.getBoundingClientRect().height, viewport: window.innerHeight};
            """, as: JSONMixed.self)
        try #require(abs(m.viewport - 500) <= 1, "instrument fault: viewport is \(m.viewport) px tall, expected 500")
        #expect(m.padding == "200px", "clause 2.1: expected padding-bottom \"200px\", got \"\(m.padding)\"")
        #expect(m.height >= 500, "clause 2.1: expected #document at least 500 px tall, got \(m.height)")
        await rig.show("# Title")
        let size = try await rig.value("return getComputedStyle(document.querySelector('#document h1')).fontSize", as: String.self)
        #expect(size == "30px", "clause 2.1: expected h1 font-size \"30px\", got \"\(size)\"")
    }

    nonisolated struct JSONMixed: Decodable { let padding: String; let height: Double; let viewport: Double }

    // clear-clause: markdown-view#2.3
    // clear-needs: display
    @Test("markdown-view#2.3: javascript, js and JavaScript blocks are coloured", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func javascriptBlocks() async {
        let rig = await PageRig.make()
        for language in ["javascript", "js", "JavaScript"] {
            await rig.show("```\(language)\nlet x = 1\n```")
            let h = await rig.highlights()
            #expect(h["syntax-keyword"]?.contains("let") == true, "clause 2.3: expected syntax-keyword to hold \"let\" for ```\(language), got \(h)")
        }
    }

    static func colour(_ rig: PageRig, _ type: String) async -> String {
        let body = """
            const norm = v => { const d = document.createElement('div'); d.style.color = v; document.body.appendChild(d); const c = getComputedStyle(d).color; d.remove(); return c; };
            const walk = (rules, name) => { let found = null;
              for (const r of rules) {
                if (r.media) { if (window.matchMedia(r.media.mediaText).matches) { const x = walk(r.cssRules, name); if (x) found = x; } }
                else if (r.selectorText) { if (r.selectorText.includes('::highlight(' + name + ')') && r.style.color) found = r.style.color; }
                else if (r.cssRules) { const x = walk(r.cssRules, name); if (x) found = x; }
              } return found; };
            const name = '\(type)';
            const bodyColour = getComputedStyle(document.body).color;
            let v = null;
            try { v = getComputedStyle(document.documentElement, '::highlight(' + name + ')').color; } catch (e) {}
            if (!v || norm(v) === bodyColour) {
              v = null;
              for (const sheet of document.styleSheets) { try { const x = walk(sheet.cssRules, name); if (x) v = x; } catch (e) {} }
            }
            return v ? norm(v) : 'none';
            """
        return (try? await rig.value(body, as: String.self)) ?? "<error>"
    }

    // clear-clause: markdown-view#2.3
    // clear-needs: display
    @Test("markdown-view#2.3: keyword and string colours, light and dark", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func syntaxColours() async throws {
        let rig = await PageRig.make()
        rig.page.webView.appearance = NSAppearance(named: .aqua)
        await rig.show("```swift\nlet s = \"a\"\n```")
        let ref = try await rig.value("const d = document.createElement('div'); d.style.color = '#010203'; document.body.appendChild(d); const c = getComputedStyle(d).color; d.remove(); return c;", as: String.self)
        try #require(ref == "rgb(1, 2, 3)", "instrument fault: reference colour read back as \(ref)")
        let light = ["syntax-keyword": "rgb(155, 35, 147)", "syntax-string": "rgb(196, 26, 22)"]
        let dark = ["syntax-keyword": "rgb(255, 122, 178)", "syntax-string": "rgb(255, 129, 112)"]
        for (appearance, expected, label) in [(NSAppearance.Name.aqua, light, "light"), (.darkAqua, dark, "dark")] {
            rig.page.webView.appearance = NSAppearance(named: appearance)
            for (type, rgb) in expected {
                var got = await Self.colour(rig, type)
                _ = await waitFor("2.3", "\(type) colour to read \(rgb) in \(label) appearance", timeout: 3) { got = await Self.colour(rig, type); return got == rgb }
                #expect(got == rgb, "clause 2.3: expected \(type) \(rgb) in \(label) appearance, got \(got)")
            }
        }
    }
}
