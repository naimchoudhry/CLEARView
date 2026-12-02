import AppKit
import Foundation
import Testing
import WebKit
import MarkdownViewContract
import MarkdownView

nonisolated struct JSBox<T: Decodable>: Decodable { let v: T }

@MainActor final class RecordingOpener: MarkdownLinkOpening {
    var urls: [URL] = []
    func open(_ url: URL) { urls.append(url) }
}

@MainActor final class LocalFileLog {
    var paths: [String] = []
}

/// A page with a recording opener and recording `onOpenLocalFile`.
@MainActor final class PageRig {
    static let sentinel = URL(string: "https://sentinel.invalid/")!
    static let sentinelMarkdown = "\n\n[sentinel](https://sentinel.invalid/)"

    let page: any MarkdownPageHosting
    let opener: RecordingOpener
    let local: LocalFileLog

    init(page: any MarkdownPageHosting, opener: RecordingOpener, local: LocalFileLog) {
        self.page = page
        self.opener = opener
        self.local = local
    }

    static func make(root: URL? = nil) async -> PageRig {
        let opener = RecordingOpener()
        let log = LocalFileLog()
        let configuration = MarkdownViewConfiguration(root: root, opener: opener, onOpenLocalFile: { log.paths.append($0) })
        let page = await MarkdownViewUnit.makePage(configuration: configuration)
        page.webView.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        return PageRig(page: page, opener: opener, local: log)
    }

    func show(_ text: String, at path: String = "doc.md") async {
        await page.show(MarkdownDocument(text: text, relativePath: path))
    }

    /// Runs a JavaScript function body in the page and ignores the result.
    func run(_ body: String) async {
        _ = try? await page.webView.callAsyncJavaScript(body, arguments: [:], in: nil, contentWorld: .page)
    }

    /// Runs a JavaScript function body (with `return`) in the page and decodes its JSON-serialisable result.
    func value<T: Decodable>(_ body: String, as type: T.Type = T.self) async throws -> T {
        let script = "const r = await (async () => { \(body) })(); return JSON.stringify({v: r === undefined ? null : r});"
        let raw = try await page.webView.callAsyncJavaScript(script, arguments: [:], in: nil, contentWorld: .page)
        let text = try #require(raw as? String, "script returned no text")
        return try JSONDecoder().decode(JSBox<T>.self, from: Data(text.utf8)).v
    }

    func click(_ selector: String, index: Int = 0) async {
        await run("document.querySelectorAll(\(Self.literal(selector)))[\(index)].click();")
    }

    /// Waits until a click on the sentinel link has arrived (so earlier messages have too), then a little longer.
    func settle(_ clause: String) async {
        await run("document.querySelector('a[href=\"https://sentinel.invalid/\"]').click();")
        _ = await waitFor(clause, "the sentinel link click to reach the opener") { self.opener.urls.contains(Self.sentinel) }
        try? await Task.sleep(for: .milliseconds(300))
    }

    var openedWithoutSentinel: [URL] { opener.urls.filter { $0 != Self.sentinel } }

    static func literal(_ s: String) -> String {
        let data = (try? JSONEncoder().encode([s])) ?? Data("[\"\"]".utf8)
        let text = String(decoding: data, as: UTF8.self)
        return String(text.dropFirst().dropLast())
    }

    func location() async -> String {
        (try? await value("return location.href", as: String.self)) ?? "<error>"
    }

    func highlights() async -> [String: [String]] {
        let body = "const out = {}; for (const [name, h] of CSS.highlights.entries()) { if (name.startsWith('syntax-')) out[name] = [...h].map(r => r.toString()); } return out;"
        return (try? await value(body, as: [String: [String]].self)) ?? [:]
    }

    func documentText() async -> String {
        (try? await value("return document.getElementById('document').textContent", as: String.self)) ?? "<error>"
    }
}

nonisolated struct ImageState: Decodable { let complete: Bool; let w: Int }

extension PageRig {
    /// Waits until the first image in `#document` has finished (loaded or failed); returns its state.
    func imageState(_ clause: String, selector: String = "#document img", index: Int = 0, timeout: Double = 10) async -> ImageState? {
        let body = "const i = document.querySelectorAll(\(Self.literal(selector)))[\(index)]; return i ? {complete: i.complete, w: i.naturalWidth} : null;"
        var last: ImageState?
        let done = await waitFor(clause, "the image to finish loading or failing", timeout: timeout) {
            last = try? await self.value(body, as: ImageState?.self)
            return last?.complete == true
        }
        return done ? last : nil
    }
}

/// Polls `condition` until true or the deadline; records an issue naming the clause when it never happens.
@MainActor func waitFor(_ clause: String, _ what: String, timeout: Double = 5, _ condition: () async -> Bool) async -> Bool {
    let deadline = ContinuousClock.now + .milliseconds(Int(timeout * 1000))
    while ContinuousClock.now < deadline {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(25))
    }
    Issue.record("clause \(clause): never happened within \(timeout)s: \(what)")
    return false
}

func pause(_ ms: Int) async { try? await Task.sleep(for: .milliseconds(ms)) }
