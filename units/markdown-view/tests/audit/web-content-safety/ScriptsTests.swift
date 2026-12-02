import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("web-content-safety: scripts and active content")
struct ScriptsTests {
    static func ran(_ rig: PageRig) async -> String {
        (try? await rig.value("return typeof window.cvRan", as: String.self)) ?? "<error>"
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: a script element in a document does not run", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func scriptElement() async throws {
        let rig = await PageRig.make()
        await rig.show("<script>window.cvRan = 1</script>")
        await pause(300)
        let ran = await Self.ran(rig)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\", got \"\(ran)\"")
        let n = try await rig.value("return document.querySelectorAll('#document script').length", as: Int.self)
        #expect(n == 0, "clause 1.1: expected no script element in #document, got \(n)")
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: onerror on an image does not run and is removed", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func onerror() async throws {
        let rig = await PageRig.make()
        await rig.show("<img src=\"missing.png\" onerror=\"window.cvRan = 1\">")
        _ = await rig.imageState("web-content-safety#1.1")
        await pause(300)
        let ran = await Self.ran(rig)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\", got \"\(ran)\"")
        let attr = try await rig.value("const i = document.querySelector('#document img'); return i ? i.hasAttribute('onerror') : false", as: Bool.self)
        #expect(attr == false, "clause 1.1: expected the img to have no onerror attribute, but it has one")
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: a javascript: Markdown link does not run when clicked", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func javascriptMarkdownLink() async {
        let rig = await PageRig.make()
        await rig.show("[x](javascript:window.cvRan=1)" + PageRig.sentinelMarkdown)
        await rig.run("const a = document.querySelector('#document a'); if (a) a.click();")
        await rig.settle("web-content-safety#1.1")
        let ran = await Self.ran(rig)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\", got \"\(ran)\"")
        #expect(rig.openedWithoutSentinel.isEmpty && rig.local.paths.isEmpty, "clause 1.1: expected nothing at the opener or onOpenLocalFile, got \(rig.openedWithoutSentinel) and \(rig.local.paths)")
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: a javascript: link in raw HTML does not run when clicked", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func javascriptRawLink() async {
        let rig = await PageRig.make()
        await rig.show("<div><a href=\"javascript:window.cvRan=1\">x</a></div>" + PageRig.sentinelMarkdown)
        await rig.run("const a = document.querySelector('#document div a'); if (a) a.click();")
        await rig.settle("web-content-safety#1.1")
        let ran = await Self.ran(rig)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\", got \"\(ran)\"")
        #expect(rig.openedWithoutSentinel.isEmpty && rig.local.paths.isEmpty, "clause 1.1: expected nothing at the opener or onOpenLocalFile, got \(rig.openedWithoutSentinel) and \(rig.local.paths)")
    }

    static let payloads = [
        "<script>window.cvRan = 1</script>",
        "<img src=\"missing.png\" onerror=\"window.cvRan = 1\">",
        "<img src=\"javascript:window.cvRan=1\">",
        "![x](javascript:window.cvRan=1)",
        "<svg onload=\"window.cvRan = 1\"></svg>",
        "<details open ontoggle=\"window.cvRan = 1\"><summary>s</summary>t</details>",
        "<div onclick=\"window.cvRan = 1\" onmouseover=\"window.cvRan = 1\" id=\"cvdiv\">c</div>",
        "<input autofocus onfocus=\"window.cvRan = 1\">",
        "<video src=\"missing.mp4\" onloadstart=\"window.cvRan = 1\"></video>",
        "<a href=\"javascript:window.cvRan=1\" onclick=\"window.cvRan = 1\">l</a>",
        "<math><mtext><script>window.cvRan = 1</script></mtext></math>",
        "<body onload=\"window.cvRan = 1\">b</body>",
        "<img srcset=\"x\" src=x onerror=window.cvRan=1>",
        "<object data=\"javascript:window.cvRan=1\"></object>",
        "<iframe srcdoc=\"<script>parent.cvRan=1</script>\"></iframe>",
        "<style>@import 'javascript:window.cvRan=1';</style>",
        "text",
    ]

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: must not, event handlers and script vectors in raw HTML never run", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func vectors() async throws {
        let rig = await PageRig.make()
        await rig.show(Self.payloads.joined(separator: "\n\n"))
        await rig.run("""
            for (const e of document.querySelectorAll('#document *')) { try { e.click(); e.dispatchEvent(new MouseEvent('mouseover', {bubbles: true})); e.focus(); } catch (x) {} }
            """)
        await pause(500)
        let ran = await Self.ran(rig)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\" after showing script vectors, got \"\(ran)\"")
        let handlers = try await rig.value("return [...document.querySelectorAll('#document *')].filter(e => [...e.attributes].some(a => a.name.toLowerCase().startsWith('on'))).map(e => e.tagName)", as: [String].self)
        #expect(handlers.isEmpty, "clause 1.1: expected no on… attribute left in #document, found on \(handlers)")
        let scripts = try await rig.value("return document.querySelectorAll('#document script').length", as: Int.self)
        #expect(scripts == 0, "clause 1.1: expected no script in #document, got \(scripts)")
        let js = try await rig.value("return [...document.querySelectorAll('#document [href], #document [src], #document [data]')].filter(e => /^\\s*javascript:/i.test(e.getAttribute('href') || e.getAttribute('src') || e.getAttribute('data') || '')).length", as: Int.self)
        #expect(js == 0, "clause 1.1: expected no javascript: address in #document, got \(js)")
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: fuzz, random mixes of hostile snippets never run script or leave the page", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func fuzz() async throws {
        let seed = AuditSeed.make()
        var rng = SplitMix64(seed: seed)
        let rig = await PageRig.make()
        for round in 0..<40 {
            let parts = (0..<Int.random(in: 1...6, using: &rng)).map { _ in Self.payloads.randomElement(using: &rng)! }
            let separators = ["\n\n", " ", "\n", "", "<!-- -->"]
            var text = ""
            for p in parts { text += p + separators.randomElement(using: &rng)! }
            await rig.show(text, at: "d/\(round).md")
            await rig.run("for (const e of document.querySelectorAll('#document *')) { try { e.click(); } catch (x) {} }")
            await pause(100)
            let ran = await Self.ran(rig)
            let location = await rig.location()
            #expect(ran == "undefined", "clause 1.1 (seed \(seed), round \(round)): script ran for \(text.debugDescription)")
            #expect(location == "clearview://project/", "clause 2.1 (seed \(seed), round \(round)): page left to \(location) for \(text.debugDescription)")
        }
        #expect(rig.openedWithoutSentinel.allSatisfy { ["http", "https", "mailto"].contains($0.scheme?.lowercased() ?? "") }, "clause 2.3 (seed \(seed)): opener received \(rig.opener.urls)")
    }

    // clear-clause: web-content-safety#1.2
    // clear-needs: display
    @Test("web-content-safety#1.2: iframe is not shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func iframe() async throws {
        let rig = await PageRig.make()
        await rig.show("<iframe src=\"https://example.com\"></iframe>")
        let n = try await rig.value("return document.querySelectorAll('#document iframe').length", as: Int.self)
        #expect(n == 0, "clause 1.2: expected no iframe in #document, got \(n)")
        let all = try await rig.value("return document.querySelectorAll('iframe').length", as: Int.self)
        #expect(all == 0, "clause 1.2: expected no iframe in the page, got \(all)")
    }

    // clear-clause: web-content-safety#1.2
    // clear-needs: display
    @Test("web-content-safety#1.2: style element is dropped and the body stays displayed", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func styleElement() async throws {
        let rig = await PageRig.make()
        await rig.show("<style>body { display: none }</style>\n\ntext")
        let n = try await rig.value("return document.querySelectorAll('#document style').length", as: Int.self)
        let display = try await rig.value("return getComputedStyle(document.body).display", as: String.self)
        #expect(n == 0, "clause 1.2: expected no style element in #document, got \(n)")
        #expect(display != "none", "clause 1.2: expected body to be displayed, got display \"\(display)\"")
        let text = await rig.documentText()
        #expect(text.contains("text"), "clause 1.2: expected the document text \"text\" to show, got \(text.debugDescription)")
    }

    // clear-clause: web-content-safety#1.2
    // clear-needs: display
    @Test("web-content-safety#1.2: form is not shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func form() async throws {
        let rig = await PageRig.make()
        await rig.show("<form action=\"https://example.com\"><input name=\"q\"></form>")
        let n = try await rig.value("return document.querySelectorAll('#document form').length", as: Int.self)
        #expect(n == 0, "clause 1.2: expected no form in #document, got \(n)")
    }

    // clear-clause: web-content-safety#1.2
    // clear-needs: display
    @Test("web-content-safety#1.2: object, embed, link, meta and base are not shown or loaded", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func otherElements() async throws {
        let rig = await PageRig.make()
        let samples = [
            "<object data=\"https://example.com/x.swf\"></object>",
            "<embed src=\"https://example.com/x.swf\">",
            "<link rel=\"stylesheet\" href=\"https://example.com/x.css\">",
            "<meta http-equiv=\"refresh\" content=\"0;url=https://example.com/\">",
            "<base href=\"https://evil.example/\">",
        ]
        for sample in samples {
            await rig.show(sample + "\n\ntext\n\n![a](img/a.png)", at: "docs/guide.md")
            await pause(300)
            let n = try await rig.value("return document.querySelectorAll('#document object, #document embed, #document link, #document meta, #document base').length", as: Int.self)
            #expect(n == 0, "clause 1.2: expected none of object/embed/link/meta/base in #document for \(sample), got \(n)")
            let base = try await rig.value("return document.baseURI", as: String.self)
            #expect(base.hasPrefix("clearview://project/"), "clause 1.2: expected the base address to stay clearview://project/…, got \(base) after \(sample)")
            let location = await rig.location()
            #expect(location == "clearview://project/", "clause 1.2: expected the page to stay put after \(sample), location is \(location)")
        }
    }
}
