import AppKit
import SwiftUI
import Testing
import WebKit
import Foundation
import MarkdownViewContract
import MarkdownView

@MainActor private func makePage(zoom: Double) async -> any MarkdownPageHosting {
    await MarkdownViewUnit.makePage(configuration: MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, zoom: zoom))
}

@MainActor private func setZoom(_ page: any MarkdownPageHosting, _ zoom: Double) {
    var configuration = page.configuration
    configuration.zoom = zoom
    page.configuration = configuration
}

/// The web view's `pageZoom` (a `CGFloat`) as a `Double`. Read outside `#expect`: inside it, comparing a `CGFloat`
/// with a `Double` records a failure even when the two are equal (an instrument fault of the first evidence run).
@MainActor private func zoom(of web: WKWebView) -> Double { Double(web.pageZoom) }

@Suite("markdown-view: zoom")
@MainActor struct ZoomTests {
    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: makePage with zoom 1.5 shows the page at pageZoom 1.5", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func makePageZoom() async throws {
        let page = await makePage(zoom: 1.5)
        let zoomed = zoom(of: page.webView)
        #expect(zoomed == 1.5, "clause 2.4: expected pageZoom 1.5, got \(zoomed)")
        let plain = await makePage(zoom: 1)
        let one = zoom(of: plain.webView)
        #expect(one == 1, "clause 2.4: expected pageZoom 1, got \(one)")
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: makePage with a zoom of 0, -1, .infinity or .nan shows the page at 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func invalidZoomAtMake() async throws {
        for value in [0.0, -0.0, -1.0, .infinity, .nan, -.infinity] {
            let page = await makePage(zoom: value)
            let shown = zoom(of: page.webView)
            #expect(shown == 1, "clause 2.4: expected pageZoom 1 for zoom \(value), got \(shown)")
        }
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: boundary, a zoom above 0 (0.1) or finite (5) is shown as it is; 0 and .infinity at 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func zoomBoundaries() async throws {
        for (value, expected) in [(0.1, 0.1), (0.0, 1.0), (5.0, 5.0), (Double.infinity, 1.0)] {
            let page = await makePage(zoom: value)
            let made = zoom(of: page.webView)
            #expect(made == expected, "clause 2.4: expected pageZoom \(expected) when made with zoom \(value), got \(made)")
            setZoom(page, 2)
            setZoom(page, value)
            let set = zoom(of: page.webView)
            #expect(set == expected, "clause 2.4: expected pageZoom \(expected) after setting zoom \(value), got \(set)")
        }
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: setting a zoom of 0, -1, .infinity or .nan on a zoomed page shows the page at 1", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func invalidZoomAtSet() async throws {
        let page = await makePage(zoom: 2)
        let made = zoom(of: page.webView)
        try #require(made == 2, "instrument fault: pageZoom is \(made) after making the page at zoom 2")
        for value in [0.0, -1.0, .infinity, .nan] {
            setZoom(page, 2)
            setZoom(page, value)
            let shown = zoom(of: page.webView)
            #expect(shown == 1, "clause 2.4: expected pageZoom 1 after setting zoom \(value), got \(shown)")
        }
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: property, any finite zoom above 0 is the page's pageZoom, made or set", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func zoomProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let page = await makePage(zoom: 1)
        for round in 0..<120 {
            let value = (Double.random(in: 0.1...5, using: &rng) * 100).rounded() / 100
            setZoom(page, value)
            let set = zoom(of: page.webView)
            #expect(set == value, "clause 2.4 (seed \(seed), round \(round)): expected pageZoom \(value) after setting it, got \(set)")
            let made = await makePage(zoom: value)
            let atMake = zoom(of: made.webView)
            #expect(atMake == value, "clause 2.4 (seed \(seed), round \(round)): expected pageZoom \(value) when made at it, got \(atMake)")
        }
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: in a 1600 point wide web view, innerWidth is 1600 at zoom 1 and 800 at zoom 2", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func innerWidth() async throws {
        let rig = await PageRig.make()
        rig.page.webView.frame = CGRect(x: 0, y: 0, width: 1600, height: 800)
        await rig.show("text")
        var width = 0.0
        _ = await waitFor("2.4", "innerWidth to be 1600 at zoom 1", timeout: 3) {
            width = (try? await rig.value("return window.innerWidth", as: Double.self)) ?? 0
            return width == 1600
        }
        try #require(width == 1600, "instrument fault: innerWidth is \(width) at zoom 1, expected 1600")
        setZoom(rig.page, 2)
        _ = await waitFor("2.4", "innerWidth to become 800 at zoom 2", timeout: 3) {
            width = (try? await rig.value("return window.innerWidth", as: Double.self)) ?? 0
            return width == 800
        }
        #expect(width == 800, "clause 2.4: expected window.innerWidth 800 at zoom 2, got \(width)")
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: the zoom changes without rendering the document again, and without scrolling to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func zoomKeepsPage() async throws {
        let rig = await PageRig.make()
        await rig.show("text")
        await rig.run("document.getElementById('document').firstElementChild.dataset.cvMarker = '1';")
        let before = try await rig.value("return document.getElementById('document').firstElementChild.dataset.cvMarker || ''", as: String.self)
        try #require(before == "1", "instrument fault: the marker was not set on #document's first child")
        setZoom(rig.page, 2)
        let zoomed = zoom(of: rig.page.webView)
        #expect(zoomed == 2, "clause 2.4: expected pageZoom 2, got \(zoomed)")
        await pause(300)
        let after = try await rig.value("return document.getElementById('document').firstElementChild.dataset.cvMarker || ''", as: String.self)
        #expect(after == "1", "clause 2.4: expected #document's first child to keep its property after the zoom changed, it was rendered again (marker \(after.debugDescription))")
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: must not, a zoom change doesn't scroll the page back to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func zoomDoesNotScrollToTop() async throws {
        let rig = await PageRig.make()
        await rig.show(PageRig.numberedParagraphs(200))
        await rig.run("window.scrollTo(0, 2000);")
        await pause(150)
        let before = try await rig.scrollY()
        try #require(before > 0, "instrument fault: scrolling did not move window.scrollY (got \(before))")
        for zoom in [1.5, 2.0, 1.0] {
            setZoom(rig.page, zoom)
            await pause(300)
            let after = try await rig.scrollY()
            #expect(after > 0, "clause 2.4: expected the page not to scroll back to the top when the zoom became \(zoom) (was \(before)), got window.scrollY \(after)")
        }
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: must not, the page isn't magnified as an image: the layout viewport shrinks and the text stays 15px", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func notMagnified() async throws {
        let rig = await PageRig.make()
        rig.page.webView.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        await rig.show("text")
        setZoom(rig.page, 2)
        var width = 0.0
        _ = await waitFor("2.4", "innerWidth to be 600 at zoom 2", timeout: 3) {
            width = (try? await rig.value("return window.innerWidth", as: Double.self)) ?? 0
            return width == 600
        }
        let scale = try await rig.value("return window.visualViewport ? window.visualViewport.scale : 1", as: Double.self)
        let size = try await rig.value("return getComputedStyle(document.getElementById('document')).fontSize", as: String.self)
        let magnification = Double(rig.page.webView.magnification)
        #expect(magnification == 1, "clause 2.4: expected webView.magnification 1 at zoom 2, got \(magnification)")
        #expect(scale == 1, "clause 2.4: expected visualViewport.scale 1 at zoom 2, got \(scale)")
        #expect(width == 600, "clause 2.4: expected the layout viewport 600 wide at zoom 2 in a 1200 point view, got \(width)")
        #expect(size == "15px", "clause 2.4: expected font-size 15px in CSS pixels at zoom 2, got \(size)")
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: at zoom 2 the column's widest width, the text and the images are twice their size, in points", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func sizesScale() async throws {
        // The view is wide enough (2400 points) for the column at its widest, 880 px, to fit at zoom 2 (1200 CSS px).
        let rig = await PageRig.make()
        rig.page.webView.frame = CGRect(x: 0, y: 0, width: 2400, height: 800)
        await rig.show("text\n\n![b](data:image/png;base64,\(PNGFixtures.b.base64EncodedString()))")
        let image = await rig.imageState("2.4")
        try #require(image?.w == 5, "instrument fault: the 5 x 4 image didn't load (state \(String(describing: image)))")
        // Sizes in CSS px times the page's zoom: points.
        func measure(_ zoom: Double) async throws -> (column: Double, line: Double, image: Double) {
            var width = 0.0
            _ = await waitFor("2.4", "innerWidth to be \(2400 / zoom) at zoom \(zoom)", timeout: 3) {
                width = (try? await rig.value("return window.innerWidth", as: Double.self)) ?? 0
                return width == 2400 / zoom
            }
            let m = try await rig.value("""
                const r = document.getElementById('document').getBoundingClientRect();
                const range = document.createRange(); range.selectNodeContents(document.querySelector('#document p'));
                return {column: r.width, line: range.getBoundingClientRect().height, image: document.querySelector('#document img').getBoundingClientRect().width};
                """, as: [String: Double].self)
            return ((m["column"] ?? 0) * zoom, (m["line"] ?? 0) * zoom, (m["image"] ?? 0) * zoom)
        }
        let one = try await measure(1)
        try #require(abs(one.column - 880) <= 1, "instrument fault: the column is \(one.column) points at zoom 1, expected 880")
        try #require(abs(one.image - 5) <= 0.5, "instrument fault: the 5 px image is \(one.image) points wide at zoom 1")
        setZoom(rig.page, 2)
        let two = try await measure(2)
        #expect(abs(two.column - 2 * one.column) <= 1, "clause 2.4: expected the column to be \(2 * one.column) points at zoom 2, got \(two.column)")
        #expect(abs(two.line - 2 * one.line) <= 1, "clause 2.4: expected a line of text to be \(2 * one.line) points tall at zoom 2, got \(two.line)")
        #expect(abs(two.image - 2 * one.image) <= 0.5, "clause 2.4: expected the image to be \(2 * one.image) points wide at zoom 2, got \(two.image)")
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: lines wrap again to fit at a higher zoom", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func linesWrap() async throws {
        let rig = await PageRig.make()
        rig.page.webView.frame = CGRect(x: 0, y: 0, width: 800, height: 800)
        let sentence = (1...120).map { "word\($0)" }.joined(separator: " ")
        await rig.show(sentence)
        func lines() async throws -> Double {
            try await rig.value("""
                const range = document.createRange(); range.selectNodeContents(document.querySelector('#document p'));
                return new Set([...range.getClientRects()].map(r => Math.round(r.top))).size;
                """, as: Double.self)
        }
        let atOne = try await lines()
        try #require(atOne > 1, "instrument fault: the 120 words fit on \(atOne) line at zoom 1")
        setZoom(rig.page, 2)
        var atTwo = atOne
        _ = await waitFor("2.4", "the text to wrap onto more lines at zoom 2", timeout: 3) {
            atTwo = (try? await lines()) ?? atOne
            return atTwo > atOne
        }
        #expect(atTwo > atOne, "clause 2.4: expected more than \(atOne) lines at zoom 2 in the same view, got \(atTwo)")
        let overflow = try await rig.value("return document.documentElement.scrollWidth - window.innerWidth", as: Double.self)
        #expect(overflow <= 1, "clause 2.4: expected no horizontal overflow at zoom 2, the page is \(overflow) CSS px too wide")
        // The view (800 points, 400 CSS px at zoom 2) is narrower than the column at its widest (1760 points), so it
        // limits the column.
        let column = try await rig.value("return document.getElementById('document').getBoundingClientRect().width - window.innerWidth", as: Double.self)
        #expect(column <= 1, "clause 2.4: expected the column no wider than the view at zoom 2, it is \(column) CSS px wider")
    }

    // clear-clause: markdown-view#2.4
    // clear-needs: display
    @Test("markdown-view#2.4: through makeView, a view updated with zoom 1.25 has pageZoom 1.25", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func viewZoom() async throws {
        let document = MarkdownDocument(text: "text", relativePath: "a.md")
        let first = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, zoom: 1)
        let host = ViewHost(document, first)
        defer { host.window.close() }
        guard await host.waitForText("2.4", "text"), let web = host.web else { return }
        let atOne = zoom(of: web)
        #expect(atOne == 1, "clause 2.4: expected pageZoom 1 for a view made with zoom 1, got \(atOne)")
        host.update(document, MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, zoom: 1.25))
        _ = await waitFor("2.4", "the view's page to get pageZoom 1.25", timeout: 5) { zoom(of: web) == 1.25 }
        let updated = zoom(of: web)
        #expect(updated == 1.25, "clause 2.4: expected pageZoom 1.25 after updating the view with zoom 1.25, got \(updated)")
    }
}
