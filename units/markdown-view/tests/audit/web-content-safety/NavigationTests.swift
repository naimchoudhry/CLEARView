import AppKit
import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("web-content-safety: navigation and windows")
struct NavigationTests {
    // clear-clause: web-content-safety#2.1
    @Test("web-content-safety#2.1: navigation decisions")
    func decisions() {
        let page = URL(string: "clearview://project/")!
        let cases: [(String, Bool, MarkdownNavigationDecision)] = [
            ("clearview://project/", false, .allow),
            ("clearview://project/", true, .cancel),
            ("https://example.com/", false, .cancel),
            ("clearview://project/docs/a.md", true, .cancel),
        ]
        for (text, loaded, expected) in cases {
            let got = MarkdownViewUnit.navigationDecision(for: URL(string: text)!, pageHasLoaded: loaded)
            #expect(got == expected, "clause 2.1: (\(text), pageHasLoaded: \(loaded)) expected \(expected), got \(got)")
        }
        #expect(MarkdownViewUnit.navigationDecision(for: page, pageHasLoaded: false) == .allow, "clause 2.1: the page's own address must be allowed before it has loaded")
    }

    // clear-clause: web-content-safety#2.1
    @Test("web-content-safety#2.1: every other address is cancelled, before and after loading")
    func property() {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let schemes = ["https", "http", "file", "javascript", "data", "ftp", "about", "clearview", "CLEARVIEW", "x-apple.systempreferences", "mailto", "blob", "tel"]
        let hosts = ["example.com", "project", "other", "localhost", "PROJECT", ""]
        let paths = ["", "/", "/a", "/docs/a.md", "/img/a.png", "/../x", "/a/b/c?x=1", "/a#f", "//x", "/%2E%2E/x"]
        var count = 0
        for round in 0..<200 {
            let text = "\(schemes.randomElement(using: &rng)!)://\(hosts.randomElement(using: &rng)!)\(paths.randomElement(using: &rng)!)"
            guard let url = URL(string: text) else { continue }
            if text == "clearview://project/" { continue }
            count += 1
            for loaded in [false, true] {
                let got = MarkdownViewUnit.navigationDecision(for: url, pageHasLoaded: loaded)
                #expect(got == .cancel, "clause 2.1 (seed \(seed), round \(round)): (\(text), pageHasLoaded: \(loaded)) expected .cancel, got \(got)")
            }
        }
        #expect(count >= 100, "clause 2.1: generated only \(count) addresses (seed \(seed))")
        for text in ["javascript:alert(1)", "data:text/html,hi", "about:blank", "mailto:a@b.c", "file:///etc/hosts"] {
            for loaded in [false, true] {
                let got = MarkdownViewUnit.navigationDecision(for: URL(string: text)!, pageHasLoaded: loaded)
                #expect(got == .cancel, "clause 2.1: (\(text), pageHasLoaded: \(loaded)) expected .cancel, got \(got)")
            }
        }
        let own = MarkdownViewUnit.navigationDecision(for: MarkdownPageNames.pageURL, pageHasLoaded: true)
        #expect(own == .cancel, "clause 2.1: the page's own address after loading must be cancelled (reload), got \(own)")
    }

    // clear-clause: web-content-safety#2.1
    // clear-needs: display
    @Test("web-content-safety#2.1: clicking an external link leaves the page where it is", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func linkClickStays() async {
        let rig = await PageRig.make()
        await rig.show("[x](https://example.com)" + PageRig.sentinelMarkdown)
        await rig.click("#document a", index: 0)
        await rig.settle("web-content-safety#2.1")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 2.1: expected location.href \"clearview://project/\", got \"\(location)\"")
    }

    // clear-clause: web-content-safety#2.1
    // clear-needs: display
    @Test("web-content-safety#2.1: must not, script navigation and reload are cancelled", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func scriptNavigation() async throws {
        let rig = await PageRig.make()
        await rig.show("marker text")
        for target in ["https://example.com/", "clearview://project/docs/a.md", "clearview://project/", "javascript:void(0)", "data:text/html,hi", "file:///etc/hosts"] {
            await rig.run("location.href = \(PageRig.literal(target));")
            await pause(400)
            let location = await rig.location()
            #expect(location == "clearview://project/", "clause 2.1: after script navigation to \(target) expected location \"clearview://project/\", got \"\(location)\"")
        }
        await rig.run("location.assign('https://example.com/'); location.replace('https://example.com/');")
        await rig.run("location.reload();")
        await pause(600)
        let text = await rig.documentText()
        #expect(text.contains("marker text"), "clause 2.1: expected the shown document to survive a reload attempt (reload is cancelled), #document holds \(text.debugDescription)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 2.1: expected location \"clearview://project/\", got \"\(location)\"")
    }

    // clear-clause: web-content-safety#2.1
    // clear-needs: app
    @Test("web-content-safety#2.1: context-menu commands do not navigate", .disabled("NOT RUN: needs app: right-click in the pane and try Reload, Open Link, Go Back; the pane must stay on the same document"), .timeLimit(.minutes(1)))
    func contextMenu() {}

    // clear-clause: web-content-safety#2.2
    // clear-needs: display
    @Test("web-content-safety#2.2: a target=_blank link opens no window and goes to the opener once", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func blankTarget() async {
        let rig = await PageRig.make()
        await rig.show("<div><a href=\"https://example.com/\" target=\"_blank\">x</a></div>" + PageRig.sentinelMarkdown)
        let windowsBefore = NSApplication.shared.windows.count
        await rig.click("#document div a", index: 0)
        _ = await waitFor("web-content-safety#2.2", "the opener to receive https://example.com/") { !rig.openedWithoutSentinel.isEmpty }
        await rig.settle("web-content-safety#2.2")
        #expect(rig.openedWithoutSentinel == [URL(string: "https://example.com/")!], "clause 2.2: expected the opener to receive https://example.com/ once, got \(rig.openedWithoutSentinel)")
        #expect(NSApplication.shared.windows.count == windowsBefore, "clause 2.2: expected \(windowsBefore) windows, got \(NSApplication.shared.windows.count)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 2.2: expected the page to stay put, location is \(location)")
    }

    // clear-clause: web-content-safety#2.2
    // clear-needs: display
    @Test("web-content-safety#2.2: must not, a local link with target=_blank and window.open open no window", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func noWindows() async {
        let rig = await PageRig.make()
        await rig.show("<div><a href=\"other.md\" target=\"_blank\">x</a></div>" + PageRig.sentinelMarkdown, at: "docs/guide.md")
        let windowsBefore = NSApplication.shared.windows.count
        await rig.click("#document div a", index: 0)
        await rig.run("window.open('https://example.com/', '_blank'); window.open('clearview://project/', 'other');")
        await rig.settle("web-content-safety#2.2")
        #expect(rig.local.paths == ["docs/other.md"], "clause 2.2: expected onOpenLocalFile to receive docs/other.md once, got \(rig.local.paths)")
        #expect(NSApplication.shared.windows.count == windowsBefore, "clause 2.2: expected \(windowsBefore) windows, got \(NSApplication.shared.windows.count)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 2.2: expected the page to stay put, location is \(location)")
    }

    // clear-clause: web-content-safety#2.2
    // clear-needs: app
    @Test("web-content-safety#2.2: context-menu Open Link in New Window opens nothing", .disabled("NOT RUN: needs app: right-click a link in the pane; there must be no 'Open Link in New Window' that works, and no new window appears"), .timeLimit(.minutes(1)))
    func contextMenuNewWindow() {}

    // clear-clause: web-content-safety#2.3
    // clear-needs: display
    @Test("web-content-safety#2.3: file, tel, app-scheme, data and ftp links reach nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func otherSchemesClicked() async {
        let rig = await PageRig.make()
        await rig.show("[f](file:///etc/hosts) [t](tel:123) [a](x-apple.systempreferences:) [d](data:text/html,hi) [g](ftp://example.com/f)" + PageRig.sentinelMarkdown)
        for i in 0..<5 { await rig.click("#document a", index: i) }
        await rig.settle("web-content-safety#2.3")
        #expect(rig.openedWithoutSentinel.isEmpty, "clause 2.3: expected the opener to receive nothing, got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths.isEmpty, "clause 2.3: expected onOpenLocalFile to receive nothing, got \(rig.local.paths)")
        let location = await rig.location()
        #expect(location == "clearview://project/", "clause 2.1: expected the page to stay put, location is \(location)")
    }

    // clear-clause: web-content-safety#2.3
    // clear-needs: display
    @Test("web-content-safety#2.3: must not, raw HTML links with other schemes reach nothing", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func rawOtherSchemes() async {
        let rig = await PageRig.make()
        let hrefs = ["file:///etc/hosts", "FILE:///etc/hosts", "JavaScript:window.cvRan=1", "tel:123", "x-apple.systempreferences:", "data:text/html,hi", "ftp://example.com/f", "//example.com/x", "blob:https://example.com/x", "about:blank", "clearview://project/other"]
        let links = hrefs.map { "<a href=\"\($0)\" target=\"_blank\">l</a>" }.joined()
        await rig.show("<div>\(links)</div>" + PageRig.sentinelMarkdown)
        for i in 0..<hrefs.count { await rig.click("#document div a", index: i) }
        await rig.settle("web-content-safety#2.3")
        #expect(rig.openedWithoutSentinel.isEmpty, "clause 2.3: expected the opener to receive nothing for \(hrefs), got \(rig.openedWithoutSentinel)")
        #expect(rig.local.paths.isEmpty, "clause 2.3: expected onOpenLocalFile to receive nothing, got \(rig.local.paths)")
    }

    // clear-clause: web-content-safety#2.3
    @Test("web-content-safety#2.3: only http, https and mailto addresses can be external")
    func externalSchemesOnly() {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let schemes = ["file", "javascript", "data", "ftp", "tel", "x-apple.systempreferences", "about", "blob", "sms", "FILE", "JaVaScRiPt", "clearview", "http", "https", "mailto", "HTTPS"]
        for round in 0..<200 {
            let scheme = schemes.randomElement(using: &rng)!
            let rest = ["//example.com/x", "x@y.z", "alert(1)", "", "/etc/hosts", "text/html,hi"].randomElement(using: &rng)!
            let href = scheme + ":" + rest
            let got = MarkdownViewUnit.linkTarget(forHref: href, inDocumentAt: "docs/guide.md")
            let allowed = ["http", "https", "mailto"].contains(scheme.lowercased())
            if case .external = got {
                #expect(allowed, "clause 2.3 (seed \(seed), round \(round)): \(href) must not be external, got \(got)")
            }
            if !allowed { #expect(got == .ignored, "clause 2.3 (seed \(seed), round \(round)): expected .ignored for \(href), got \(got)") }
        }
    }
}
