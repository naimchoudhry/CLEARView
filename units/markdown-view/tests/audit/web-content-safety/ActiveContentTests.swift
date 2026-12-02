import Testing
import Foundation
import MarkdownViewContract
import MarkdownView

@Suite("web-content-safety: attributes and loads")
struct ActiveContentTests {
    static let hostile = ["vbscript:window.cvRan=1", "data:text/html,<b>x</b>", "data:text/html;base64,PGI+", "java&#9;script:window.cvRan=1", "jav&#10;ascript:window.cvRan=1",
                          "java&#x09;script:window.cvRan=1", "vb&#13;script:window.cvRan=1", "da&#9;ta:text/html,x", "  javascript:window.cvRan=1", "JaVaScRiPt:window.cvRan=1"]

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: java&#9;script: link loses its href", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func tabbedScheme() async throws {
        let rig = await PageRig.make()
        await rig.show("<div><a href=\"java&#9;script:window.cvRan=1\">x</a></div>" + PageRig.sentinelMarkdown)
        let has = try await rig.value("return document.querySelector('#document div a').hasAttribute('href')", as: Bool.self)
        #expect(has == false, "clause 1.1: expected the a to have no href")
        await rig.run("document.querySelector('#document div a').click();")
        await rig.settle("web-content-safety#1.1")
        let ran = try await rig.value("return typeof window.cvRan", as: String.self)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\", got \"\(ran)\"")
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: must not, javascript:, vbscript: and data:text/html addresses are removed from any attribute, tabs and line breaks included", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func hostileAddresses() async throws {
        let rig = await PageRig.make()
        let scan = """
            return [...document.querySelectorAll('#document *')].flatMap(e => [...e.attributes]
              .filter(a => /^(javascript|vbscript|data:text\\/html)/i.test(a.value.replace(/[\\t\\n\\r ]/g, '')) || /^(javascript:|vbscript:|data:text\\/html)/i.test(a.value.replace(/[\\t\\n\\r]/g, '').trim()))
              .map(a => e.tagName + '@' + a.name + '=' + a.value));
            """
        for value in Self.hostile {
            await rig.show("<div><a href=\"\(value)\">a</a><img src=\"\(value)\"><video poster=\"\(value)\"></video><a title=\"t\" href=\"\(value)\" id=\"b\">b</a></div>")
            await rig.run("document.querySelectorAll('#document a').forEach(a => a.click());")
            await pause(150)
            let left = try await rig.value(scan, as: [String].self)
            #expect(left.isEmpty, "clause 1.1: expected no hostile address left for \(value.debugDescription), found \(left)")
            let ran = try await rig.value("return typeof window.cvRan", as: String.self)
            #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\" for \(value.debugDescription), got \"\(ran)\"")
        }
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: must not, formaction and srcdoc attributes are removed", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func formactionAndSrcdoc() async throws {
        let rig = await PageRig.make()
        await rig.show("<div><button formaction=\"https://example.com/\">b</button><input type=\"submit\" formaction=\"https://example.com/\"><img srcdoc=\"<script>window.cvRan=1</script>\" src=\"a.png\"><div srcdoc=\"x\">d</div></div>")
        await pause(300)
        let left = try await rig.value("return [...document.querySelectorAll('#document *')].filter(e => e.hasAttribute('formaction') || e.hasAttribute('srcdoc')).map(e => e.tagName)", as: [String].self)
        #expect(left.isEmpty, "clause 1.1: expected no formaction or srcdoc attribute left, found on \(left)")
        let ran = try await rig.value("return typeof window.cvRan", as: String.self)
        #expect(ran == "undefined", "clause 1.1: expected typeof window.cvRan \"undefined\", got \"\(ran)\"")
    }

    // clear-clause: web-content-safety#1.1
    // clear-needs: display
    @Test("web-content-safety#1.1: must not, attributes that only mention a scheme's name are kept", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func harmlessMentions() async throws {
        let rig = await PageRig.make()
        await rig.show("<div><img alt=\"JavaScript logo\" src=\"a.png\"></div>")
        let alt = try await rig.value("const i = document.querySelector('#document img'); return i ? i.getAttribute('alt') : null", as: String?.self)
        #expect(alt == "JavaScript logo", "clause 1.1: expected the img to keep alt \"JavaScript logo\", got \(String(describing: alt))")
        await rig.show("<pre data-lang=\"javascript\"><code>let x = 1</code></pre>")
        let lang = try await rig.value("const p = document.querySelector('#document pre'); return p ? p.getAttribute('data-lang') : null", as: String?.self)
        #expect(lang == "javascript", "clause 1.1: expected the code block to keep data-lang \"javascript\", got \(String(describing: lang))")
    }

    // clear-clause: web-content-safety#1.2
    // clear-needs: display
    @Test("web-content-safety#1.2: frame, frameset, applet and portal are not shown", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func moreBlockedElements() async throws {
        let rig = await PageRig.make()
        let samples = [
            "<frameset cols=\"50%,50%\"><frame src=\"https://example.com/\"></frameset>",
            "<div><frame src=\"https://example.com/\"></div>",
            "<div><applet code=\"X.class\" archive=\"https://example.com/x.jar\"></applet></div>",
            "<div><portal src=\"https://example.com/\"></portal></div>",
            "<div><object data=\"https://example.com/x\"></object><embed src=\"https://example.com/x\"></div>",
        ]
        for sample in samples {
            await rig.show(sample + "\n\ntext")
            let n = try await rig.value("return document.querySelectorAll('#document frame, #document frameset, #document applet, #document portal, #document object, #document embed').length", as: Int.self)
            #expect(n == 0, "clause 1.2: expected none of frame/frameset/applet/portal/object/embed in #document for \(sample), got \(n)")
        }
    }

    // clear-clause: web-content-safety#1.2
    // clear-needs: display
    @Test("web-content-safety#1.2: must not, blocked elements are never added to the live document, so no load starts", .enabled(if: AuditEnvironment.provides("display")), .timeLimit(.minutes(1)))
    func neverStartsALoad() async throws {
        let rig = await PageRig.make()
        let base = "clearview://project/"
        // Records the tag of every element ever added to #document, even one added and removed in the same task.
        await rig.run("""
            window.cvAdded = [];
            const walk = n => { if (n.nodeType === 1) { window.cvAdded.push(n.tagName.toLowerCase()); n.querySelectorAll('*').forEach(e => window.cvAdded.push(e.tagName.toLowerCase())); } };
            window.cvObserver = new MutationObserver(records => { for (const r of records) r.addedNodes.forEach(walk); });
            window.cvObserver.observe(document.getElementById('document'), {childList: true, subtree: true});
            """)
        func drain() async -> [String] {
            let seen = (try? await rig.value("await new Promise(r => setTimeout(r, 250)); const a = window.cvAdded.slice(); window.cvAdded.length = 0; return a;", as: [String].self)) ?? []
            return seen
        }
        // Reference: an allowed element must be seen (instrument check).
        await rig.show("<p>reference</p>")
        let reference = await drain()
        try #require(reference.contains("p"), "instrument fault: the observer did not record the reference <p>, got \(reference)")

        let blocked: Set<String> = ["iframe", "frame", "frameset", "object", "embed", "applet", "portal", "form", "style", "link", "meta", "base"]
        let samples = [
            "<div><object data=\"\(base)probe.png\"></object><embed src=\"\(base)probe.png\"></div>",
            "<iframe src=\"\(base)probe.html\"></iframe>",
            "<frameset cols=\"50%,50%\"><frame src=\"\(base)probe.html\"></frameset>",
            "<div><applet code=\"X.class\" archive=\"\(base)probe.jar\"></applet></div>",
            "<div><portal src=\"\(base)probe.html\"></portal></div>",
            "<link rel=\"stylesheet\" href=\"\(base)probe.css\">",
            "<style>body { background: url(\(base)probe.png) }</style>",
            "<link rel=\"preload\" as=\"image\" href=\"\(base)probe.png\">",
            "<meta http-equiv=\"refresh\" content=\"0;url=https://example.com/\">",
            "<base href=\"https://example.com/\">",
            "<form action=\"https://example.com/\"><input name=\"q\"></form>",
        ]
        for sample in samples {
            await rig.show(sample + "\n\ntext")
            let seen = await drain()
            let hits = seen.filter { blocked.contains($0) }
            #expect(!seen.isEmpty, "instrument fault: nothing recorded for \(sample)")
            #expect(hits.isEmpty, "clause 1.2: expected no blocked element ever added to #document for \(sample), recorded \(hits)")
        }
    }
}
