import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("markdown-view: front matter look")
struct FrontMatterLookTests {
    nonisolated struct BoxStyle: Decodable, Equatable {
        let borderWidth: String, borderColour: String, radius: String, paddingTop: String, paddingLeft: String, fontSize: String
        let dtColour: String, ddColour: String, ddWhiteSpace: String, ddFamily: String
        let rowGap: String, columnGap: String
    }

    static func boxStyle(_ rig: PageRig) async throws -> BoxStyle {
        try await rig.value("""
            const box = document.querySelector('#document .md-front-matter');
            const dt = box.querySelector('dt'), dd = box.querySelector('dd');
            const b = getComputedStyle(box);
            return {borderWidth: b.borderTopWidth, borderColour: b.borderTopColor, radius: b.borderTopLeftRadius,
                    paddingTop: b.paddingTop, paddingLeft: b.paddingLeft, fontSize: b.fontSize,
                    dtColour: getComputedStyle(dt).color, ddColour: getComputedStyle(dd).color,
                    ddWhiteSpace: getComputedStyle(dd).whiteSpace, ddFamily: getComputedStyle(dd).fontFamily,
                    rowGap: getComputedStyle(box.querySelector('dl')).rowGap, columnGap: getComputedStyle(box.querySelector('dl')).columnGap};
            """, as: BoxStyle.self)
    }

    /// Shows `text` in `appearance`, checks the instrument, and waits for the box's border colour to be `colour`.
    static func show(_ rig: PageRig, _ text: String, _ appearance: NSAppearance.Name, borderColour colour: String) async throws -> BoxStyle {
        rig.page.webView.appearance = NSAppearance(named: appearance)
        await rig.show(text)
        try await LookTests.instrumentCheck(rig)
        var got = try await boxStyle(rig)
        _ = await waitFor("2.6", "the front matter box to take the \(appearance.rawValue) colours", timeout: 3) {
            got = (try? await boxStyle(rig)) ?? got
            return got.borderColour == colour
        }
        return got
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: the box, names and values in light appearance", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func lightLook() async throws {
        let rig = await PageRig.make()
        let got = try await Self.show(rig, "---\nkind: add\n---\n\nWhy", .aqua, borderColour: "rgb(209, 217, 224)")
        let expected = BoxStyle(borderWidth: "1px", borderColour: "rgb(209, 217, 224)", radius: "6px", paddingTop: "8px", paddingLeft: "14px", fontSize: "12.75px",
                                dtColour: "rgb(89, 99, 110)", ddColour: "rgb(31, 35, 40)", ddWhiteSpace: "pre-wrap", ddFamily: got.ddFamily, rowGap: "2px", columnGap: "16px")
        #expect(got == expected, "clause 2.6: expected \(expected), got \(got)")
        #expect(got.ddFamily.hasPrefix("ui-monospace"), "clause 2.6: expected a dd font-family starting with \"ui-monospace\", got \"\(got.ddFamily)\"")
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: the box, names and values in dark appearance", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func darkLook() async throws {
        let rig = await PageRig.make()
        let got = try await Self.show(rig, "---\nkind: add\n---\n\nWhy", .darkAqua, borderColour: "rgb(61, 68, 77)")
        #expect(got.borderColour == "rgb(61, 68, 77)", "clause 2.6: expected border colour \"rgb(61, 68, 77)\", got \"\(got.borderColour)\"")
        #expect(got.dtColour == "rgb(145, 152, 161)", "clause 2.6: expected dt colour \"rgb(145, 152, 161)\", got \"\(got.dtColour)\"")
        #expect(got.ddColour == "rgb(230, 237, 243)", "clause 2.6: expected dd colour \"rgb(230, 237, 243)\", got \"\(got.ddColour)\"")
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: the look follows the appearance as it changes, light, dark and light again", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func followsAppearance() async throws {
        let rig = await PageRig.make()
        let text = "---\nkind: add\n---\n\nWhy"
        let light = try await Self.show(rig, text, .aqua, borderColour: "rgb(209, 217, 224)")
        #expect(light.borderColour == "rgb(209, 217, 224)" && light.dtColour == "rgb(89, 99, 110)", "clause 2.6: expected light border and dt colours, got \(light)")
        let dark = try await Self.show(rig, text, .darkAqua, borderColour: "rgb(61, 68, 77)")
        #expect(dark.borderColour == "rgb(61, 68, 77)" && dark.dtColour == "rgb(145, 152, 161)" && dark.ddColour == "rgb(230, 237, 243)", "clause 2.6: expected dark colours, got \(dark)")
        let again = try await Self.show(rig, text, .aqua, borderColour: "rgb(209, 217, 224)")
        #expect(again.borderColour == "rgb(209, 217, 224)" && again.ddColour == "rgb(31, 35, 40)", "clause 2.6: expected light colours again, got \(again)")
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: the box's other borders and paddings, line height, and the text at 0.85 of the page's size", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func boxMetrics() async throws {
        let rig = await PageRig.make()
        rig.page.webView.appearance = NSAppearance(named: .aqua)
        await rig.show("---\nkind: add\n---\n\nWhy")
        try await LookTests.instrumentCheck(rig)
        let m = try await rig.value("""
            const box = document.querySelector('#document .md-front-matter');
            const b = getComputedStyle(box);
            const sides = ['Top', 'Right', 'Bottom', 'Left'];
            return {
              borders: sides.map(s => b['border' + s + 'Width']),
              colours: sides.map(s => b['border' + s + 'Color']),
              paddings: sides.map(s => b['padding' + s]),
              radii: ['TopLeft', 'TopRight', 'BottomRight', 'BottomLeft'].map(c => b['border' + c + 'Radius']),
              boxFont: parseFloat(b.fontSize), pageFont: parseFloat(getComputedStyle(document.getElementById('document')).fontSize),
              lineHeight: b.lineHeight,
              dtFont: parseFloat(getComputedStyle(box.querySelector('dt')).fontSize), ddFont: parseFloat(getComputedStyle(box.querySelector('dd')).fontSize),
              ddLine: getComputedStyle(box.querySelector('dd')).lineHeight
            };
            """, as: JSONMetrics.self)
        #expect(m.borders == ["1px", "1px", "1px", "1px"], "clause 2.6: expected 1px borders on all sides, got \(m.borders)")
        #expect(m.colours == Array(repeating: "rgb(209, 217, 224)", count: 4), "clause 2.6: expected the border colour on all sides, got \(m.colours)")
        #expect(m.paddings == ["8px", "14px", "8px", "14px"], "clause 2.6: expected paddings [8px, 14px, 8px, 14px], got \(m.paddings)")
        #expect(m.radii == Array(repeating: "6px", count: 4), "clause 2.6: expected 6px rounded corners, got \(m.radii)")
        #expect(abs(m.boxFont - m.pageFont * 0.85) <= 0.01, "clause 2.6: expected the box's font size \(m.pageFont * 0.85), got \(m.boxFont)")
        #expect(abs(m.dtFont - m.boxFont) <= 0.01 && abs(m.ddFont - m.boxFont) <= 0.01, "clause 2.6: expected dt and dd text at the box's size \(m.boxFont), got dt \(m.dtFont), dd \(m.ddFont)")
        for (what, line) in [("box", m.lineHeight), ("dd", m.ddLine)] {
            let px = Double(line.replacingOccurrences(of: "px", with: ""))
            #expect(px != nil && abs(px! - m.boxFont * 1.5) <= 0.05, "clause 2.6: expected the \(what)'s line height \(m.boxFont * 1.5)px (1.5), got \"\(line)\"")
        }
    }

    nonisolated struct JSONMetrics: Decodable {
        let borders: [String], colours: [String], paddings: [String], radii: [String]
        let boxFont: Double, pageFont: Double, lineHeight: String, dtFont: Double, ddFont: Double, ddLine: String
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: both values start at one left edge, 16 px right of the widest name", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func alignedColumn() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nkind: add\nemergency: false\n---")
        await pause(200)
        let m = try await rig.value("""
            const box = document.querySelector('#document .md-front-matter');
            const dts = [...box.querySelectorAll('dt')], dds = [...box.querySelectorAll('dd')];
            const wide = dts.find(e => e.textContent === 'emergency');
            return {ddLefts: dds.map(e => e.getBoundingClientRect().left), wideRight: wide ? wide.getBoundingClientRect().right : null, count: dds.length};
            """, as: JSONColumn.self)
        try #require(m.count == 2 && m.wideRight != nil, "instrument fault: expected two dds and a dt \"emergency\", got \(m)")
        let right = m.wideRight ?? 0
        #expect(abs(m.ddLefts[0] - m.ddLefts[1]) <= 0.5, "clause 2.6: expected both dds at the same left edge, got \(m.ddLefts)")
        for left in m.ddLefts {
            #expect(abs(left - (right + 16)) <= 1, "clause 2.6: expected a dd's left edge 16 px (± 1) right of the dt's right edge \(right), got \(left)")
        }
    }

    nonisolated struct JSONColumn: Decodable { let ddLefts: [Double]; let wideRight: Double?; let count: Int }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: a long value wraps inside the box's padding, on more than one line", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func longValueWraps() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nlong: " + String(repeating: "x", count: 300) + "\n---")
        try await LookTests.instrumentCheck(rig)
        await pause(200)
        let m = try await rig.value("""
            const box = document.querySelector('#document .md-front-matter');
            const dd = box.querySelector('dd');
            const r = document.createRange(); r.selectNodeContents(dd);
            const textRight = Math.max(...[...r.getClientRects()].map(c => c.right));
            return {ddRight: dd.getBoundingClientRect().right, boxRight: box.getBoundingClientRect().right,
                    ddHeight: dd.getBoundingClientRect().height, line: parseFloat(getComputedStyle(dd).lineHeight),
                    textRight: textRight, scroll: box.scrollWidth, client: box.clientWidth, lines: r.getClientRects().length};
            """, as: [String: Double].self)
        let ddRight = m["ddRight"] ?? .infinity, boxRight = m["boxRight"] ?? 0, height = m["ddHeight"] ?? 0, line = m["line"] ?? .infinity
        try #require(line.isFinite && line > 0, "instrument fault: expected a numeric dd line height, got \(m)")
        #expect(height > line * 1.5, "clause 2.6: expected the dd more than one line tall (a line is \(line) px), got a height of \(height)")
        #expect(boxRight - ddRight >= 15 - 0.01, "clause 2.6: expected the dd's right edge at least 15 px left of the box's right edge \(boxRight), got \(ddRight) (\(boxRight - ddRight) px)")
        #expect(boxRight - (m["textRight"] ?? .infinity) >= 15 - 0.01, "clause 2.6: expected the wrapped text inside the box's padding (right edge at most \(boxRight - 15)), got \(m["textRight"] ?? -1)")
        #expect((m["scroll"] ?? .infinity) <= (m["client"] ?? 0) + 0.5, "clause 2.6: expected no horizontal overflow in the box, got scrollWidth \(m["scroll"] ?? -1) over clientWidth \(m["client"] ?? -1)")
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: one field's row ends 2 px above the next field's row", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func rowGapBetweenFields() async throws {
        let rig = await PageRig.make()
        await rig.show("---\nkind: add\nticket: CV-7\nemergency: false\n---")
        try await LookTests.instrumentCheck(rig)
        await pause(200)
        let m = try await rig.value("""
            const box = document.querySelector('#document .md-front-matter');
            const dts = [...box.querySelectorAll('dt')], dds = [...box.querySelectorAll('dd')];
            const rows = dts.map((dt, i) => { const a = dt.getBoundingClientRect(), b = dds[i].getBoundingClientRect(); return {top: Math.min(a.top, b.top), bottom: Math.max(a.bottom, b.bottom)}; });
            return {rows: rows, gapRow: getComputedStyle(box.querySelector('dl')).rowGap, count: dts.length};
            """, as: JSONRows.self)
        try #require(m.count == 3 && m.rows.count == 3, "instrument fault: expected three fields, got \(m)")
        for i in 0..<2 {
            let gap = m.rows[i + 1].top - m.rows[i].bottom
            #expect(abs(gap - 2) <= 1, "clause 2.6: expected 2 px (± 1) between field \(i) and field \(i + 1), got \(gap) (rows \(m.rows))")
        }
        #expect(m.gapRow == "2px", "clause 2.6: expected the dl's row-gap \"2px\", got \"\(m.gapRow)\"")
    }

    nonisolated struct JSONRows: Decodable {
        struct Row: Decodable { let top: Double; let bottom: Double }
        let rows: [Row]; let gapRow: String; let count: Int
    }

    // clear-clause: markdown-view#2.6
    // clear-needs: display
    @Test("markdown-view#2.6: a front matter with no fields shows no box, and one entry with an empty name shows", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func emptyFrontMatter() async throws {
        let rig = await PageRig.make()
        await rig.show("---\n---\n\ntext")
        let hidden = try await rig.value("const e = document.querySelector('#document .md-front-matter'); return e ? getComputedStyle(e).display : null", as: String?.self)
        #expect(hidden == "none", "clause 2.6: expected the md-front-matter element's display \"none\" for an empty front matter, got \(String(describing: hidden))")
        await rig.show("---\n# a comment\n---")
        let shown = try await rig.value("const e = document.querySelector('#document .md-front-matter'); return e ? getComputedStyle(e).display : null", as: String?.self)
        #expect(shown != nil && shown != "none", "clause 2.6: expected the md-front-matter element for one entry with an empty name to be shown, got display \(String(describing: shown))")
    }
}
