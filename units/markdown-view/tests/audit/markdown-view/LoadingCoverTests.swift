import AppKit
import Testing
import WebKit
import Foundation
import MarkdownViewContract
import MarkdownView

/// Records everything told to `onLoading`, in order, with when it was told.
@MainActor final class LoadingLog {
    var told: [String?] = []
    var times: [ContinuousClock.Instant] = []

    func record(_ text: String?) {
        told.append(text)
        times.append(.now)
    }

    func clear() {
        told.removeAll()
        times.removeAll()
    }
}

/// A page whose configuration records `onLoading`; `delay` nil leaves the configuration's own default.
@MainActor private func loadingPage(delay: Duration?, root: URL? = nil) async -> (rig: PageRig, log: LoadingLog) {
    let log = LoadingLog()
    var configuration = MarkdownViewConfiguration(root: root, onOpenLocalFile: { _ in }, onLoading: { log.record($0) })
    if let delay { configuration.loadingDelay = delay }
    let page = await MarkdownViewUnit.makePage(configuration: configuration)
    page.webView.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
    return (PageRig(page: page, opener: RecordingOpener(), local: LocalFileLog()), log)
}

/// Makes the page's converter take `milliseconds` longer, so a document is slow to show.
@MainActor private func slowConverter(_ rig: PageRig, milliseconds: Int) async {
    await rig.run("""
        const original = Markdown.toHTML;
        Markdown.toHTML = (text) => { const end = Date.now() + \(milliseconds); while (Date.now() < end) {} return original.call(Markdown, text); };
        """)
}

@Suite("markdown-view: the loading cover")
@MainActor struct LoadingCoverTests {
    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: with loadingDelay 0, another document is told \"Loading b.md…\" then nil, both before show returns", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func delayZero() async throws {
        let (rig, log) = await loadingPage(delay: .zero)
        await rig.show("# One", at: "docs/a.md")
        log.clear()
        await rig.show("# Next", at: "docs/b.md")
        let atReturn = log.told
        #expect(atReturn == ["Loading b.md…", nil], "clause 1.12: expected onLoading told [\"Loading b.md…\", nil] before show returned, got \(atReturn)")
        await pause(500)
        #expect(log.told == atReturn, "clause 1.12: expected nothing more told after show returned, got \(log.told)")
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: with loadingDelay 10 seconds, another document that shows at once is told nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func longDelay() async throws {
        let (rig, log) = await loadingPage(delay: .seconds(10))
        await rig.show("# One", at: "docs/a.md")
        await rig.show("# Next", at: "docs/b.md")
        await pause(500)
        #expect(log.told.isEmpty, "clause 1.12: expected onLoading told nothing, got \(log.told)")
        let text = await rig.documentText()
        #expect(text == "Next", "clause 1.12: expected the page to show \"Next\", got \(text.debugDescription)")
    }

    // clear-clause: markdown-view#1.12, markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.12: must not cover the same path shown again with other text, even with loadingDelay 0", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func samePathOtherText() async throws {
        let (rig, log) = await loadingPage(delay: .zero)
        await rig.show("# One", at: "docs/a.md")
        log.clear()
        await rig.show("# One\n\nTwo", at: "docs/a.md")
        await pause(500)
        #expect(log.told.isEmpty, "clause 1.12: expected onLoading told nothing for the same document with other text, got \(log.told)")
    }

    // clear-clause: markdown-view#1.12, markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.12: must not cover the same path shown again with other text, even when that is slow", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func samePathOtherTextSlow() async throws {
        let (rig, log) = await loadingPage(delay: .milliseconds(100))
        await rig.show("# One", at: "docs/a.md")
        await slowConverter(rig, milliseconds: 1000)
        log.clear()
        let start = ContinuousClock.now
        await rig.show("# One\n\nTwo", at: "docs/a.md")
        let took = ContinuousClock.now - start
        try #require(took >= .milliseconds(900), "instrument fault: the slowed converter did not slow show (it took \(took))")
        await pause(500)
        #expect(log.told.isEmpty, "clause 1.12: expected onLoading told nothing for the same document with other text, got \(log.told)")
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: the first document a page shows, with loadingDelay 0, is told \"Loading a.md…\" then nil", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func firstDocument() async throws {
        let (rig, log) = await loadingPage(delay: .zero)
        #expect(log.told.isEmpty, "clause 1.12: expected nothing told before any document is shown, got \(log.told)")
        await rig.show("# One", at: "docs/a.md")
        #expect(log.told == ["Loading a.md…", nil], "clause 1.12: expected onLoading told [\"Loading a.md…\", nil], got \(log.told)")
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: must not cover a quick document within the default delay", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func quickWithinDefault() async throws {
        let (rig, log) = await loadingPage(delay: nil)
        let delay = rig.page.configuration.loadingDelay
        #expect(delay == .milliseconds(200), "clause 1.12: expected the default loadingDelay 0.2 seconds, got \(delay)")
        await rig.show("# One", at: "docs/a.md")
        await pause(500)
        log.clear()
        let start = ContinuousClock.now
        await rig.show("# Next", at: "docs/b.md")
        let took = ContinuousClock.now - start
        await pause(500)
        if took < .milliseconds(150) {
            #expect(log.told.isEmpty, "clause 1.12: expected onLoading told nothing for a document shown in \(took), got \(log.told)")
        } else {
            // Under load the document may be late, so a cover is allowed; only a whole, correct one. That a late
            // document must be covered is checked with a slowed converter, below.
            #expect(log.told.isEmpty || log.told == ["Loading b.md…", nil], "clause 1.12: after a show that took \(took), expected nothing or [\"Loading b.md…\", nil], got \(log.told)")
        }
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: a slow document is covered only once the delay has passed, well before show returns, and uncovered once it has shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func slowPastDelay() async throws {
        let (rig, log) = await loadingPage(delay: .milliseconds(300))
        await rig.show("# One", at: "a.md")
        await slowConverter(rig, milliseconds: 2000)
        log.clear()
        let start = ContinuousClock.now
        await rig.show("# Next", at: "b.md")
        let returned = ContinuousClock.now
        try #require(returned - start >= .milliseconds(1900), "instrument fault: the slowed converter did not slow show (it took \(returned - start))")
        _ = await waitFor("1.12", "onLoading to be told nil after the slow document showed") { log.told.count >= 2 }
        await pause(300)
        #expect(log.told == ["Loading b.md…", nil], "clause 1.12: expected onLoading told [\"Loading b.md…\", nil], got \(log.told)")
        guard log.times.count >= 2 else { return }
        let covered = log.times[0] - start
        let uncovered = log.times[1] - start
        let ahead = returned - log.times[0]
        #expect(covered >= .milliseconds(290), "clause 1.12: expected the cover no sooner than 300 ms after the show was asked for, got \(covered)")
        #expect(ahead >= .milliseconds(500), "clause 1.12: expected the cover while the document was still being shown, at least 500 ms before show returned, got \(ahead) before (cover after \(covered))")
        #expect(uncovered >= .milliseconds(1900), "clause 1.12: expected the cover to stay until the document had shown (2 s), uncovered after \(uncovered)")
    }

    // clear-clause: markdown-view#1.12, markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#1.12: the delay counts from when the document was asked for, not from when the page gets to it", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func delayFromAsking() async throws {
        let (rig, log) = await loadingPage(delay: .milliseconds(300))
        await rig.show("# One", at: "a.md")
        await slowConverter(rig, milliseconds: 2000)
        log.clear()
        let start = ContinuousClock.now
        // The same document with other text is never covered (1.9), and keeps the page busy while b.md waits.
        let update = makeCall { await rig.show("# One\n\nTwo", at: "a.md") }
        let next = makeCall { await rig.show("# Next", at: "b.md") }
        await update.value
        await next.value
        let took = ContinuousClock.now - start
        try #require(took >= .milliseconds(3900), "instrument fault: the slowed converter did not slow the two shows (they took \(took))")
        _ = await waitFor("1.12", "onLoading to be told nil after the last document showed") { log.told.count >= 2 }
        await pause(300)
        #expect(log.told == ["Loading b.md…", nil], "clause 1.12: expected onLoading told [\"Loading b.md…\", nil], got \(log.told)")
        guard let first = log.times.first else { return }
        let covered = first - start
        #expect(covered >= .milliseconds(290) && covered <= .milliseconds(1500), "clause 1.12: expected the cover about 300 ms after b.md was asked for, while the page was still showing the document before it (2 s), got \(covered)")
    }

    // clear-clause: markdown-view#1.12, markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#1.12: b.md, c.md and b.md again without waiting: the last thing told is nil, only once the second b.md has shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func askedAgain() async throws {
        let (rig, log) = await loadingPage(delay: .zero)
        await rig.show("# One", at: "docs/a.md")
        // Each show takes at least 600 ms, so a nil told sooner than all three shows take came before the last.
        await slowConverter(rig, milliseconds: 600)
        log.clear()
        let start = ContinuousClock.now
        let first = makeCall { await rig.show("# B", at: "docs/b.md") }
        let second = makeCall { await rig.show("# C", at: "docs/c.md") }
        let third = makeCall { await rig.show("# B", at: "docs/b.md") }
        await first.value
        await second.value
        await third.value
        let took = ContinuousClock.now - start
        try #require(took >= .milliseconds(1700), "instrument fault: the slowed converter did not slow the three shows (they took \(took))")
        _ = await waitFor("1.12", "onLoading to be told nil after the last document showed") { log.told.contains(nil) }
        await pause(500)
        let nils = log.told.indices.filter { log.told[$0] == nil }
        #expect(nils == [log.told.count - 1], "clause 1.12: expected nil told once, as the last thing, got \(log.told)")
        #expect(log.told.dropLast().last == "Loading b.md…", "clause 1.12: expected \"Loading b.md…\" to be the last text told, got \(log.told)")
        if let index = nils.first {
            let uncovered = log.times[index] - start
            #expect(uncovered >= .milliseconds(1700), "clause 1.12: expected nil only once the second docs/b.md had shown (three shows of 600 ms), got it after \(uncovered)")
        }
        let text = await rig.documentText()
        #expect(text == "B", "clause 1.12: expected the page to show \"B\", got \(text.debugDescription)")
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: a slow document that still shows within the delay is told nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func slowWithinDelay() async throws {
        let (rig, log) = await loadingPage(delay: .seconds(5))
        await rig.show("# One", at: "a.md")
        await slowConverter(rig, milliseconds: 500)
        log.clear()
        let start = ContinuousClock.now
        await rig.show("# Next", at: "b.md")
        let took = ContinuousClock.now - start
        try #require(took >= .milliseconds(400), "instrument fault: the slowed converter did not slow show (it took \(took))")
        await pause(500)
        #expect(log.told.isEmpty, "clause 1.12: expected onLoading told nothing, got \(log.told)")
    }

    // clear-clause: markdown-view#1.12, markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#1.12: two documents asked for without waiting are told \"Loading b.md…\", \"Loading c.md…\", then nil once", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func twoAtOnce() async throws {
        let (rig, log) = await loadingPage(delay: .zero)
        await rig.show("# One", at: "docs/a.md")
        log.clear()
        let second = makeCall { await rig.show("# B", at: "docs/b.md") }
        let third = makeCall { await rig.show("# C", at: "docs/c.md") }
        await second.value
        await third.value
        _ = await waitFor("1.12", "onLoading to be told nil after the last document showed") { log.told.contains(nil) }
        await pause(500)
        #expect(log.told == ["Loading b.md…", "Loading c.md…", nil], "clause 1.12: expected [\"Loading b.md…\", \"Loading c.md…\", nil], got \(log.told)")
        let text = await rig.documentText()
        #expect(text == "C", "clause 1.12: expected the page to show \"C\", got \(text.debugDescription)")
    }

    // clear-clause: markdown-view#1.12, markdown-view#1.8
    // clear-needs: display
    @Test("markdown-view#1.12: the same path from another opened folder is covered like another document", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func otherRoot() async throws {
        let (rig, log) = await loadingPage(delay: .zero, root: URL(fileURLWithPath: "/tmp/P", isDirectory: true))
        await rig.show("# One", at: "docs/a.md")
        var configuration = rig.page.configuration
        configuration.root = URL(fileURLWithPath: "/tmp/Q", isDirectory: true)
        rig.page.configuration = configuration
        log.clear()
        await rig.show("# One", at: "docs/a.md")
        #expect(log.told == ["Loading a.md…", nil], "clause 1.12: expected onLoading told [\"Loading a.md…\", nil] after the root changed, got \(log.told)")
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: display
    @Test("markdown-view#1.12: property, the loading text names the last part of the document's path", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func nameProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let (rig, log) = await loadingPage(delay: .zero)
        let names = ["a.md", "README.md", "clear", "b c.md", "café.md", "x.y.z", ".hidden", "naïve ✓.md", "a#b.md", "100%.md", "q?.md", "REV-10.md"]
        var last = ""
        for round in 0..<100 {
            var path = last
            while path == last {
                path = (0..<Int.random(in: 1...4, using: &rng)).map { _ in names.randomElement(using: &rng)! }.joined(separator: "/")
            }
            last = path
            let name = String(path.split(separator: "/").last!)
            log.clear()
            await rig.show("text \(round)", at: path)
            #expect(log.told == ["Loading \(name)…", nil], "clause 1.12 (seed \(seed), round \(round), path \(path)): expected [\"Loading \(name)…\", nil], got \(log.told)")
        }
    }

    // clear-clause: markdown-view#1.12, markdown-view#1.7, markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.12: through makeView, another document is covered and uncovered, and the same path is not", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func throughView() async throws {
        let log = LoadingLog()
        let configuration = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, loadingDelay: .zero, onLoading: { log.record($0) })
        let host = ViewHost(MarkdownDocument(text: "one", relativePath: "docs/a.md"), configuration)
        defer { host.window.close() }
        guard await host.waitForText("1.12", "one") else { return }
        _ = await waitFor("1.12", "the first document's cover to be told and removed") { log.told.count >= 2 }
        await pause(300)
        #expect(log.told == ["Loading a.md…", nil], "clause 1.12: expected the first document told [\"Loading a.md…\", nil], got \(log.told)")
        log.clear()
        host.update(MarkdownDocument(text: "two", relativePath: "docs/b.md"), configuration)
        guard await host.waitForText("1.12", "two") else { return }
        _ = await waitFor("1.12", "the second document's cover to be told and removed") { log.told.count >= 2 }
        await pause(300)
        #expect(log.told == ["Loading b.md…", nil], "clause 1.12: expected [\"Loading b.md…\", nil] for another document, got \(log.told)")
        log.clear()
        host.update(MarkdownDocument(text: "two", relativePath: "docs/b.md"), configuration)
        await pause(300)
        host.update(MarkdownDocument(text: "three", relativePath: "docs/b.md"), configuration)
        guard await host.waitForText("1.12", "three") else { return }
        await pause(300)
        #expect(log.told.isEmpty, "clause 1.12: expected nothing told for the same document, or its new text, got \(log.told)")
    }

    // clear-clause: markdown-view#1.12
    // clear-needs: app
    @Test("markdown-view#1.12: in the running app, a document that takes long to draw stays covered until it is drawn", .disabled("NOT RUN: needs app: open CLEARView's own folder, choose clear/VERSION in the sidebar and then clear/bin/clear: within a moment VERSION is gone and an empty page in the page's background colour shows a spinning progress indicator and \"Loading clear…\". It stays until the script appears in its colours, which may take a few seconds; VERSION never shows in between, and neither does a blank page without the spinner before the script"), .timeLimit(.minutes(1)))
    func runningAppSlowToDraw() {}

    // clear-clause: markdown-view#1.12
    // clear-needs: app
    @Test("markdown-view#1.12: in the running app, a slow file shows an empty page with a spinner and its loading text, and a quick one doesn't", .disabled("NOT RUN: needs app: open CLEARView's own folder, choose README.md and then clear/bin/clear: after a moment the README is gone and an empty page in the page's background colour shows a spinning progress indicator and \"Loading clear…\", then the script appears. Choose README.md again: it shows with no empty page in between. Then choose clear/bin/clear again and, while the empty page is up, click, scroll and Control-click in it: nothing happens, no menu of the hidden document opens and no link is followed; once the script shows, it is at its top, and README.md never flashes back. Look in light and in dark appearance"), .timeLimit(.minutes(1)))
    func runningApp() {}
}
