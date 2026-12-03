import AppKit
import Foundation
import Testing
import WebKit
import MarkdownViewContract
import MarkdownView

@MainActor private func paragraphs(_ n: Int) -> String {
    (1...n).map { "Paragraph \($0)" }.joined(separator: "\n\n")
}

/// Scrolls the page to `y` and returns where it ended up; fails as an instrument fault if the page did not move.
@MainActor private func scrolled(_ rig: PageRig, to y: Int) async throws -> Double {
    await rig.run("window.scrollTo(0, \(y));")
    await pause(150)
    let got = try await rig.value("return window.scrollY", as: Double.self)
    try #require(got > 0, "instrument fault: scrolling a long document did not move window.scrollY (got \(got))")
    return got
}

@MainActor private func scrollY(_ rig: PageRig) async throws -> Double {
    try await rig.value("return window.scrollY", as: Double.self)
}

@MainActor private func children(_ rig: PageRig) async throws -> [String] {
    try await rig.value("return [...document.getElementById('document').children].map(e => e.tagName + ':' + e.textContent)", as: [String].self)
}

@MainActor private func paragraphCount(_ rig: PageRig) async throws -> Int {
    try await rig.value("return document.querySelectorAll('#document > p').length", as: Int.self)
}

@Suite("markdown-view scrolling on show")
@MainActor struct ScrollTests {
    // clear-clause: markdown-view#1.8
    // clear-needs: display
    @Test("markdown-view#1.8: another path replaces the content and scrolls to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func anotherPath() async throws {
        let rig = await PageRig.make()
        await rig.show(paragraphs(200), at: "docs/a.md")
        let before = try await scrolled(rig, to: 2000)
        await rig.show("# Next", at: "docs/b.md")
        await pause(150)
        let tags = try await children(rig)
        let y = try await scrollY(rig)
        #expect(tags == ["H1:Next"], "clause 1.8: expected #document to hold only [H1:Next], got \(tags)")
        #expect(y == 0, "clause 1.8: expected window.scrollY 0 after showing another path (was \(before)), got \(y)")
    }

    // clear-clause: markdown-view#1.8
    // clear-needs: display
    @Test("markdown-view#1.8: another opened folder replaces the content and scrolls to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func anotherRoot() async throws {
        let p = URL(fileURLWithPath: "/tmp/P", isDirectory: true)
        let q = URL(fileURLWithPath: "/tmp/Q", isDirectory: true)
        let rig = await PageRig.make(root: p)
        await rig.show(paragraphs(200), at: "docs/a.md")
        let before = try await scrolled(rig, to: 2000)
        rig.page.configuration.root = q
        await rig.show(paragraphs(300), at: "docs/a.md")
        await pause(150)
        let n = try await paragraphCount(rig)
        let y = try await scrollY(rig)
        #expect(n == 300, "clause 1.8: expected 300 paragraphs in #document, got \(n)")
        #expect(y == 0, "clause 1.8: expected window.scrollY 0 after showing from another root (was \(before)), got \(y)")
    }

    // clear-clause: markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.9: same document with an added paragraph keeps the scroll position", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func addedParagraph() async throws {
        let rig = await PageRig.make()
        await rig.show(paragraphs(200), at: "docs/a.md")
        let before = try await scrolled(rig, to: 2000)
        try #require(before == 2000, "instrument fault: expected scroll to 2000, got \(before)")
        await rig.show(paragraphs(201), at: "docs/a.md")
        await pause(150)
        let n = try await paragraphCount(rig)
        let y = try await scrollY(rig)
        #expect(n == 201, "clause 1.9: expected 201 paragraphs in #document, got \(n)")
        #expect(y == 2000, "clause 1.9: expected window.scrollY still 2000, got \(y)")
    }

    // clear-clause: markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.9: same document cut short scrolls as far down as the page now reaches", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func cutShort() async throws {
        let rig = await PageRig.make()
        await rig.show(paragraphs(200), at: "docs/a.md")
        _ = try await scrolled(rig, to: 2000)
        await rig.show("# Short", at: "docs/a.md")
        await pause(150)
        let tags = try await children(rig)
        let y = try await scrollY(rig)
        let reach = try await rig.value("return Math.max(0, document.scrollingElement.scrollHeight - window.innerHeight)", as: Double.self)
        #expect(tags == ["H1:Short"], "clause 1.9: expected #document to hold only [H1:Short], got \(tags)")
        #expect(y == reach, "clause 1.9: expected window.scrollY \(reach) (scrollHeight less innerHeight), got \(y)")
    }

    // clear-clause: markdown-view#1.9
    // clear-needs: display
    @Test("markdown-view#1.9: must not, a changed text does not scroll back to the top", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func notBackToTop() async throws {
        let rig = await PageRig.make()
        await rig.show(paragraphs(200), at: "docs/a.md")
        let before = try await scrolled(rig, to: 1500)
        // Several saves in a row, each with other text, same path and root.
        for extra in 1...3 {
            await rig.show(paragraphs(200) + "\n\nEdit \(extra)", at: "docs/a.md")
            await pause(150)
            let y = try await scrollY(rig)
            #expect(y > 0, "clause 1.9: expected the page not to return to the top (was \(before)), got \(y) after edit \(extra)")
            #expect(y == before, "clause 1.9: expected window.scrollY \(before) after edit \(extra), got \(y)")
        }
    }
}
