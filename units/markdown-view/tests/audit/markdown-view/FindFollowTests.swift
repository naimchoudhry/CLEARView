import AppKit
import SwiftUI
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@MainActor final class FinderBox {
    var pages: [any MarkdownFinding] = []
}

@Suite("markdown-view: finding follows the document, hands out the page, runs in order")
@MainActor struct FindFollowTests {
    // MARK: 6.8

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: \"cat cat cat\" with match 2 current, then \"cat cat\" at the same path reports 2 matches, current 1; then \"dog\" 0 matches, current nil", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fewerRemain() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat cat", at: "a.md")
        _ = await rig.find("cat")
        _ = await rig.page.selectMatch(2)
        log.results.removeAll()
        await rig.show("cat cat", at: "a.md")
        #expect(log.results == [MarkdownFindResult(count: 2, current: 1, error: nil)], "clause 6.8: expected one report of 2 matches, current 1 before show returned, got \(log.results)")
        log.results.removeAll()
        await rig.show("dog", at: "a.md")
        #expect(log.results == [MarkdownFindResult(count: 0, current: nil, error: nil)], "clause 6.8: expected one report of 0 matches, current nil when no match remains, got \(log.results)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: once no match remains, none is current when matches come back at the same path", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noneRemainsThenBack() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat cat", at: "a.md")
        _ = await rig.find("cat")
        _ = await rig.page.selectMatch(1)
        await rig.show("dog", at: "a.md")
        log.results.removeAll()
        await rig.show("cat cat", at: "a.md")
        #expect(log.results == [MarkdownFindResult(count: 2, current: nil, error: nil)], "clause 6.8: expected one report of 2 matches, current nil (there was none), got \(log.results)")
        let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        #expect(current.isEmpty, "clause 6.8: expected no range in find-current, got \(current)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: \"cat cat cat\" at a.md, then \"cat dog cat\" at b.md reports 2 matches, no current match, and the page is at the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func anotherDocument() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat cat", at: "a.md")
        _ = await rig.find("cat")
        log.results.removeAll()
        await rig.show("cat dog cat", at: "b.md")
        #expect(log.results == [MarkdownFindResult(count: 2, current: nil, error: nil)], "clause 6.8: expected one report of 2 matches, current nil, got \(log.results)")
        let y = try await rig.scrollY()
        #expect(y == 0, "clause 6.8: expected window.scrollY 0, got \(y)")
        let current = try await rig.highlightRanges(MarkdownPageNames.currentFindHighlight)
        let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
        #expect(all.count == 2 && current.isEmpty, "clause 6.8: expected 2 matches highlighted and none current, got find \(all), find-current \(current)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: another opened folder with the same path and text is another document: no current match", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func anotherRoot() async throws {
        let rig = await PageRig.make(root: URL(fileURLWithPath: "/tmp/P", isDirectory: true))
        let log = rig.recordFindResults()
        await rig.show("cat cat", at: "docs/a.md")
        _ = await rig.find("cat")
        log.results.removeAll()
        var configuration = rig.page.configuration
        configuration.root = URL(fileURLWithPath: "/tmp/Q", isDirectory: true)
        rig.page.configuration = configuration
        await rig.show("cat cat", at: "docs/a.md")
        #expect(log.results == [MarkdownFindResult(count: 2, current: nil, error: nil)], "clause 6.8: expected one report of 2 matches, current nil after the root changed, got \(log.results)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: showing the same document again through show re-searches and reports it, keeping the current index", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func sameDocumentThroughShow() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat cat", at: "a.md")
        _ = await rig.find("cat")
        _ = await rig.page.selectMatch(1)
        log.results.removeAll()
        await rig.show("cat cat cat", at: "a.md")
        #expect(log.results == [MarkdownFindResult(count: 3, current: 1, error: nil)], "clause 6.8: expected one report of 3 matches, current 1, got \(log.results)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: with no current match, the same document with other text keeps it that way", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func keepsNoCurrent() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat cat", at: "a.md")
        _ = await rig.find("cat")
        await rig.show("cat dog", at: "b.md")
        log.results.removeAll()
        await rig.show("cat cat cat cat", at: "b.md")
        #expect(log.results == [MarkdownFindResult(count: 4, current: nil, error: nil)], "clause 6.8: expected one report of 4 matches, current nil, got \(log.results)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: the current index stays when more matches remain", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func moreRemain() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat", at: "a.md")
        _ = await rig.find("cat")
        _ = await rig.page.selectMatch(1)
        log.results.removeAll()
        await rig.show("cat cat cat cat", at: "a.md")
        #expect(log.results == [MarkdownFindResult(count: 4, current: 1, error: nil)], "clause 6.8: expected one report of 4 matches, current 1, got \(log.results)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: property, the same path with other text keeps min(index, last) and the highlights follow the new text", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func followProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        for round in 0..<100 {
            await rig.show(FindGenerator.document(&rng) + "\n\ncat cat", at: "a.md")
            let first = await rig.find("cat")
            let wanted = Int.random(in: 0..<max(1, first.count), using: &rng)
            let selected = await rig.page.selectMatch(wanted)
            log.results.removeAll()
            await rig.show(FindGenerator.document(&rng) + "\n\n" + Array(repeating: "cat", count: Int.random(in: 0...6, using: &rng)).joined(separator: " "), at: "a.md")
            let text = try await rig.searchedText()
            let matches = FindOracle.literal(text, query: "cat", matchCase: false, mode: .contains)
            #expect(log.results.count == 1, "clause 6.8 (seed \(seed), round \(round)): expected one report before show returned, got \(log.results)")
            guard let reported = log.results.first else { continue }
            #expect(reported.count == matches.count && reported.error == nil, "clause 6.8 (seed \(seed), round \(round)): expected \(matches.count) matches, got \(reported)")
            if matches.isEmpty {
                #expect(reported.current == nil, "clause 6.8 (seed \(seed), round \(round)): expected no current match when none remains, got \(reported)")
            } else if let before = selected.current {
                #expect(reported.current == min(before, matches.count - 1), "clause 6.8 (seed \(seed), round \(round)): expected current \(min(before, matches.count - 1)), got \(reported)")
            }
            let all = try await rig.highlightRanges(MarkdownPageNames.findHighlight)
            #expect(all.map { [$0.start, $0.end] } == matches.map { [$0.start, $0.end] }, "clause 6.8 (seed \(seed), round \(round)): expected the highlights over \(matches.map { [$0.start, $0.end] }), got \(all)")
        }
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: must not, the new content isn't revealed: no scroll to a match", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noReveal() async throws {
        let rig = await PageRig.make()
        try await rig.resize(height: 600)
        await rig.show(PageRig.numberedParagraphs(200), at: "a.md")
        _ = await rig.find("p3")
        await rig.run("window.scrollTo(0, 2000);")
        await pause(150)
        let before = try await rig.scrollY()
        try #require(before > 0, "instrument fault: scrolling did not move window.scrollY (got \(before))")
        await rig.show(PageRig.numberedParagraphs(201), at: "a.md")
        await pause(300)
        let after = try await rig.scrollY()
        #expect(after == before, "clause 6.8: expected window.scrollY \(before) after the document changed under a search, got \(after)")
        await rig.show(PageRig.numberedParagraphs(10), at: "b.md")
        let moved = try await rig.scrollY()
        #expect(moved == 0, "clause 6.8: expected window.scrollY 0 for another document, got \(moved)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: through makeView, a view updated with the same document reports nothing more", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func viewSameDocument() async throws {
        let box = FinderBox()
        let log = FindLog()
        let configuration = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, onFinderReady: { box.pages.append($0) }, onFindResult: { log.results.append($0) })
        let document = MarkdownDocument(text: "cat", relativePath: "a.md")
        let host = ViewHost(document, configuration)
        defer { host.window.close() }
        _ = await waitFor("6.8", "the view to hand out its page", timeout: 15) { !box.pages.isEmpty }
        guard let finder = box.pages.first else { return }
        let r = await finder.find(MarkdownFindSearch(query: "cat"))
        try #require(r.count == 1, "instrument fault: expected 1 match, got \(r)")
        let reported = log.results
        host.update(document, configuration)
        await pause(600)
        #expect(log.results == reported, "clause 6.8: expected nothing more after updating the view with the same document, got \(log.results) after \(reported)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: after find(nil), showing another document reports nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func afterEnd() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat", at: "a.md")
        _ = await rig.find("cat")
        _ = await rig.page.find(nil)
        log.results.removeAll()
        await rig.show("cat", at: "b.md")
        #expect(log.results.isEmpty, "clause 6.8: expected nothing reported after find(nil), got \(log.results)")
    }

    // clear-clause: markdown-view#6.8
    // clear-needs: display
    @Test("markdown-view#6.8: must not, nothing is reported when no search was ever made", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func neverSearched() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat", at: "a.md")
        await rig.show("cat cat", at: "a.md")
        await rig.show("dog", at: "b.md")
        #expect(log.results.isEmpty, "clause 6.8: expected nothing reported while no search is active, got \(log.results)")
    }

    // MARK: 6.10

    // clear-clause: markdown-view#6.10
    // clear-needs: display
    @Test("markdown-view#6.10: the view hands out one page that finds \"cat\" once the first document is shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func finderReady() async throws {
        let box = FinderBox()
        let configuration = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, onFinderReady: { box.pages.append($0) })
        let host = ViewHost(MarkdownDocument(text: "cat", relativePath: "a.md"), configuration)
        defer { host.window.close() }
        _ = await waitFor("6.10", "onFinderReady to be called", timeout: 15) { !box.pages.isEmpty }
        await pause(500)
        #expect(box.pages.count == 1, "clause 6.10: expected onFinderReady called once, got \(box.pages.count) calls")
        guard let finder = box.pages.first else { return }
        let r = await finder.find(MarkdownFindSearch(query: "cat"))
        #expect(r.count == 1, "clause 6.10: expected the page to find 1 match for \"cat\", got \(r)")
    }

    // clear-clause: markdown-view#6.10
    // clear-needs: display
    @Test("markdown-view#6.10: updating the view with another document doesn't call onFinderReady again", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func finderReadyOnce() async throws {
        let box = FinderBox()
        let configuration = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, onFinderReady: { box.pages.append($0) })
        let host = ViewHost(MarkdownDocument(text: "cat", relativePath: "a.md"), configuration)
        defer { host.window.close() }
        _ = await waitFor("6.10", "onFinderReady to be called", timeout: 15) { !box.pages.isEmpty }
        host.update(MarkdownDocument(text: "dog", relativePath: "b.md"), configuration)
        guard await host.waitForText("6.10", "dog") else { return }
        host.update(MarkdownDocument(text: "bird", relativePath: "c.md"), configuration)
        guard await host.waitForText("6.10", "bird") else { return }
        await pause(500)
        #expect(box.pages.count == 1, "clause 6.10: expected onFinderReady called once after two updates, got \(box.pages.count) calls")
    }

    // clear-clause: markdown-view#6.10
    // clear-needs: display
    @Test("markdown-view#6.10: each page the view makes gets its own single call", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func oncePerPage() async throws {
        let boxes = [FinderBox(), FinderBox()]
        var hosts: [ViewHost] = []
        for (i, box) in boxes.enumerated() {
            let configuration = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, onFinderReady: { box.pages.append($0) })
            hosts.append(ViewHost(MarkdownDocument(text: "cat \(i)", relativePath: "a.md"), configuration))
        }
        defer { hosts.forEach { $0.window.close() } }
        for box in boxes { _ = await waitFor("6.10", "onFinderReady to be called for each view", timeout: 15) { !box.pages.isEmpty } }
        await pause(500)
        #expect(boxes.map { $0.pages.count } == [1, 1], "clause 6.10: expected one call for each of two views, got \(boxes.map { $0.pages.count })")
        if let a = boxes[0].pages.first, let b = boxes[1].pages.first {
            #expect(a !== b, "clause 6.10: expected two different pages")
        }
    }

    // clear-clause: markdown-view#6.10
    // clear-needs: display
    @Test("markdown-view#6.10: makePage with an onFinderReady, then show \"cat\" and \"dog\": it receives that page, once", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func makePageFinderReady() async throws {
        let box = FinderBox()
        let configuration = MarkdownViewConfiguration(root: nil, onOpenLocalFile: { _ in }, onFinderReady: { box.pages.append($0) })
        let page = await MarkdownViewUnit.makePage(configuration: configuration)
        await pause(300)
        #expect(box.pages.isEmpty, "clause 6.10: expected onFinderReady not called before the page has shown its first document, got \(box.pages.count) calls")
        await page.show(MarkdownDocument(text: "cat", relativePath: "a.md"))
        await page.show(MarkdownDocument(text: "dog", relativePath: "b.md"))
        _ = await waitFor("6.10", "onFinderReady to receive the page made by makePage", timeout: 5) { !box.pages.isEmpty }
        await pause(500)
        #expect(box.pages.count == 1, "clause 6.10: expected onFinderReady called once, got \(box.pages.count) calls")
        if let handed = box.pages.first {
            #expect(handed === page, "clause 6.10: expected onFinderReady to receive the page makePage returned, got another object")
        }
    }

    // MARK: 6.11

    // clear-clause: markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#6.11: two overlapping finds, \"ca\" then \"cat\", are reported in that order and each returns its own result", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func overlappingFinds() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat car")
        let first = makeCall { await rig.find("ca") }
        let second = makeCall { await rig.find("cat") }
        let r1 = await first.value
        let r2 = await second.value
        #expect(r1.count == 2, "clause 6.11: expected the first find to return 2 matches, got \(r1)")
        #expect(r2.count == 1, "clause 6.11: expected the second find to return 1 match, got \(r2)")
        #expect(log.results.map { $0.count } == [2, 1], "clause 6.11: expected onFindResult to receive 2 matches, then 1, got \(log.results)")
    }

    // clear-clause: markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#6.11: onFindResult hears each find and selectMatch before the call returns", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func reportedBeforeReturn() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat")
        let found = await rig.find("cat")
        #expect(log.results == [MarkdownFindResult(count: 2, current: 0, error: nil)], "clause 6.11: expected 2 matches, current 0 reported before find returned, got \(log.results)")
        #expect(found == log.results.first, "clause 6.11: expected find to return what was reported, got \(found)")
        let selected = await rig.page.selectMatch(1)
        #expect(log.results.last == MarkdownFindResult(count: 2, current: 1, error: nil) && log.results.count == 2, "clause 6.11: expected 2 matches, current 1 reported before selectMatch returned, got \(log.results)")
        #expect(selected == log.results.last, "clause 6.11: expected selectMatch to return what was reported, got \(selected)")
    }

    // clear-clause: markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#6.11: find(nil) reports .none", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func reportsNone() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat cat")
        _ = await rig.find("cat")
        _ = await rig.page.find(nil)
        #expect(log.results.last == MarkdownFindResult.none && log.results.count == 2, "clause 6.11: expected .none reported last, got \(log.results)")
    }

    // clear-clause: markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#6.11: a show and a find made together run in order: the find searches the new document", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func showThenFind() async throws {
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat", at: "a.md")
        _ = await rig.find("cat")
        log.results.removeAll()
        let shown = makeCall { await rig.show("cat cat cat", at: "a.md") }
        let found = makeCall { await rig.find("cat") }
        await shown.value
        let result = await found.value
        #expect(result.count == 3, "clause 6.11: expected the find to run after the show and find 3 matches, got \(result)")
        #expect(log.results.map { $0.count } == [3, 3], "clause 6.11: expected the re-search of the new document, then the find, both with 3 matches, got \(log.results)")
    }

    // clear-clause: markdown-view#6.11
    // clear-needs: display
    @Test("markdown-view#6.11: property, calls made together are reported in the order made, each with the result it returns", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func orderProperty() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        let log = rig.recordFindResults()
        await rig.show("cat car cat cot dog cat ca x", at: "a.md")
        for round in 0..<80 {
            log.results.removeAll()
            var tasks: [Task<MarkdownFindResult, Never>] = []
            for _ in 0..<Int.random(in: 2...6, using: &rng) {
                switch Int.random(in: 0..<4, using: &rng) {
                case 0: tasks.append(makeCall { await rig.page.find(nil) })
                case 1: let i = Int.random(in: -1...5, using: &rng); tasks.append(makeCall { await rig.page.selectMatch(i) })
                default: let q = ["c", "ca", "cat", "x", "o", "zzz"].randomElement(using: &rng)!; tasks.append(makeCall { await rig.find(q) })
                }
            }
            var returned: [MarkdownFindResult] = []
            for task in tasks { returned.append(await task.value) }
            #expect(log.results == returned, "clause 6.11 (seed \(seed), round \(round)): expected onFindResult to receive \(returned) in the order the calls were made, got \(log.results)")
        }
    }
}
