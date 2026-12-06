import AppKit
import SwiftUI
import Testing
import WebKit
import Foundation
import MarkdownViewContract
import MarkdownView

// Helpers for the evidence of markdown-view Requirements 2.4 and 6 only.

/// Records every result told to `onFindResult`, in order.
@MainActor final class FindLog {
    var results: [MarkdownFindResult] = []
}

nonisolated struct HLRange: Decodable, Equatable {
    /// Offsets into the searched text (6.2), UTF-16 units.
    let start: Int
    let end: Int
    let text: String
}

/// The searched text of markdown-view#6.2, worked out in the page from the clause alone: `text`, and `pos` that
/// turns a range boundary into an offset in it. A boundary in a text node is that node's offset in `text`. A boundary
/// in an element is the length of `text` once the children before it have been walked, so the start of a block's
/// content comes after the "\n" added before the block, and the end of `#document` is the end of `text`, past a "\n"
/// added before a last block that holds no text (6.9). A boundary outside what is searched is -1.
nonisolated enum FindJS {
    static let walker = #"""
    const blocks = new Set(['P','DIV','LI','H1','H2','H3','H4','H5','H6','PRE','BLOCKQUOTE','TD','TH','TR','TABLE','UL','OL','HR','BR','DT','DD','FIGCAPTION','SUMMARY']);
    const root = document.getElementById('document');
    const offsets = new Map();
    const entry = new Map();
    const after = new Map();
    let text = '';
    const walk = (n) => {
      if (n.nodeType === 3) { offsets.set(n, text.length); text += n.data; after.set(n, text.length); return; }
      if (n.nodeType !== 1 || n.tagName === 'NOSCRIPT' || n.tagName === 'TEMPLATE') { after.set(n, text.length); return; }
      if (blocks.has(n.tagName) && text !== '' && !text.endsWith('\n')) text += '\n';
      entry.set(n, text.length);
      for (const c of n.childNodes) walk(c);
      after.set(n, text.length);
    };
    entry.set(root, 0);
    for (const c of root.childNodes) walk(c);
    after.set(root, text.length);
    const pos = (node, off) => {
      if (node.nodeType === 3) return offsets.has(node) ? offsets.get(node) + off : -1;
      if (!entry.has(node)) return -1;
      if (off === 0) return entry.get(node);
      const c = node.childNodes[off - 1];
      return c && after.has(c) ? after.get(c) : -1;
    };
    const rangeText = (r) => { try { const x = document.createRange(); x.setStart(r.startContainer, r.startOffset); x.setEnd(r.endContainer, r.endOffset); return x.toString(); } catch (e) { return '<unreadable range: ' + e.message + '>'; } };
    """#
}

extension PageRig {
    /// Makes the page tell `log` each find result (6.11), keeping the rest of the configuration.
    func recordFindResults() -> FindLog {
        let log = FindLog()
        var configuration = page.configuration
        configuration.onFindResult = { log.results.append($0) }
        page.configuration = configuration
        return log
    }

    func find(_ query: String, matchCase: Bool = false, regex: Bool = false, mode: MarkdownFindMode = .contains) async -> MarkdownFindResult {
        await page.find(MarkdownFindSearch(query: query, matchCase: matchCase, usesRegularExpression: regex, mode: mode))
    }

    /// The text of `#document` as 6.2 defines it.
    func searchedText() async throws -> String {
        try await value(FindJS.walker + "return text;", as: String.self)
    }

    /// The ranges of the CSS highlight `name`, in document order, as offsets into the searched text; empty when the
    /// highlight doesn't exist.
    func highlightRanges(_ name: String) async throws -> [HLRange] {
        try await value(FindJS.walker + """
            const h = CSS.highlights.get(\(Self.literal(name)));
            return h ? [...h].map(r => ({start: pos(r.startContainer, r.startOffset), end: pos(r.endContainer, r.endOffset), text: rangeText(r)})).sort((a, b) => a.start - b.start) : [];
            """, as: [HLRange].self)
    }

    /// Where each range of the CSS highlight `name` starts and ends, as DOM boundaries: "text \"a\" at 1" for an
    /// offset in a text node, "#document at 2" or "<p> at 0" for an offset in an element.
    func highlightBoundaries(_ name: String) async throws -> [[String]] {
        try await value("""
            const root = document.getElementById('document');
            const at = (n, o) => (n.nodeType === 3 ? 'text ' + JSON.stringify(n.data) : n === root ? '#document' : '<' + n.nodeName.toLowerCase() + '>') + ' at ' + o;
            const h = CSS.highlights.get(\(Self.literal(name)));
            return h ? [...h].map(r => [at(r.startContainer, r.startOffset), at(r.endContainer, r.endOffset)]) : [];
            """, as: [[String]].self)
    }

    func scrollY() async throws -> Double {
        try await value("return window.scrollY", as: Double.self)
    }

    func innerHTML() async throws -> String {
        try await value("return document.getElementById('document').innerHTML", as: String.self)
    }

    /// A web view `height` points tall and `width` wide; fails as an instrument fault when the page's viewport
    /// isn't that size at zoom 1.
    func resize(width: Double = 1200, height: Double) async throws {
        page.webView.frame = CGRect(x: 0, y: 0, width: width, height: height)
        var inner = 0.0
        _ = await waitFor("instrument", "the viewport to be \(Int(width)) x \(Int(height)) points", timeout: 3) {
            inner = (try? await self.value("return window.innerHeight", as: Double.self)) ?? 0
            return abs(inner - height) <= 1
        }
        try #require(abs(inner - height) <= 1, "instrument fault: viewport height is \(inner), expected \(height)")
    }

    /// `n` paragraphs "p1" … "pN".
    static func numberedParagraphs(_ n: Int) -> String {
        (1...n).map { "p\($0)" }.joined(separator: "\n\n")
    }

    /// The top and bottom of the text of the paragraph whose text is `text`, relative to the view.
    func textRect(ofParagraph text: String) async throws -> (top: Double, bottom: Double) {
        let r = try await value("""
            const p = [...document.querySelectorAll('#document > p')].find(e => e.textContent === \(Self.literal(text)));
            const range = document.createRange(); range.selectNodeContents(p);
            const b = range.getBoundingClientRect();
            return {top: b.top, bottom: b.bottom};
            """, as: [String: Double].self)
        return (r["top"] ?? .nan, r["bottom"] ?? .nan)
    }

    /// Scrolls so that the paragraph `text` has its text's top (or, with `bottom`, its bottom) `y` points from the
    /// view's top; returns where it ended. Fails as an instrument fault when it can't be placed.
    @discardableResult
    func place(paragraph text: String, top y: Double? = nil, bottomFromEnd d: Double? = nil) async throws -> (top: Double, bottom: Double) {
        let height = try await value("return window.innerHeight", as: Double.self)
        let target = y ?? (height - (d ?? 0))
        let rect = try await textRect(ofParagraph: text)
        let current = y != nil ? rect.top : rect.bottom
        let scroll = try await scrollY()
        await run("window.scrollTo(0, \(scroll + current - target));")
        await pause(100)
        let now = try await textRect(ofParagraph: text)
        let measured = y != nil ? now.top : now.bottom
        try #require(abs(measured - target) <= 1, "instrument fault: expected the paragraph \(text) placed at \(target), it is at \(measured)")
        return now
    }
}

/// Makes a call to the page now, for 6.11: the call starts before this returns and runs up to its first wait, so
/// calls made one after another are made in that order, whatever order the main actor would start new tasks in.
@MainActor func makeCall<T: Sendable>(_ call: @escaping @MainActor () async -> T) -> Task<T, Never> {
    if #available(macOS 26.0, *) {
        return Task.immediate { await call() }
    }
    return Task { await call() }
}

/// Hosts `MarkdownViewUnit.makeView` in a window and reads the web view inside it.
@MainActor final class ViewHost {
    let host: NSHostingView<AnyView>
    let window: NSWindow
    var web: WKWebView?

    init(_ document: MarkdownDocument, _ configuration: MarkdownViewConfiguration) {
        host = NSHostingView(rootView: MarkdownViewUnit.makeView(document: document, configuration: configuration))
        host.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        window = AuditWindows.make(host.frame)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
    }

    func update(_ document: MarkdownDocument, _ configuration: MarkdownViewConfiguration) {
        host.rootView = MarkdownViewUnit.makeView(document: document, configuration: configuration)
        host.layoutSubtreeIfNeeded()
    }

    func js<T>(_ script: String, as: T.Type = T.self) async -> T? {
        host.layoutSubtreeIfNeeded()
        if web == nil { web = ReadOnlyTests.findWebView(host) }
        guard let web else { return nil }
        return try? await web.evaluateJavaScript(script) as? T
    }

    /// Waits until `#document` holds the text `text`.
    func waitForText(_ clause: String, _ text: String) async -> Bool {
        await waitFor(clause, "the view to show \(text.debugDescription)", timeout: 15) {
            await self.js("document.getElementById('document') ? document.getElementById('document').textContent : ''", as: String.self) == text
        }
    }
}

nonisolated enum FindGenerator {
    static let words = ["cat", "Cat", "CAT", "concat", "cats", "_cat", "été", "Été", "école", "ÉCOLE", "x", "ab12", "ab", "a.b", "f(x)",
                        "aa", "aaa", "naïve", "dog", "The", "end", "start", "x-ray", "ñandú", "a1", "b22", "$5", "Ab"]

    static func word(_ rng: inout SplitMix64) -> String { words.randomElement(using: &rng)! }

    static func inline(_ rng: inout SplitMix64) -> String {
        let w = word(&rng)
        switch Int.random(in: 0..<8, using: &rng) {
        case 0: return "**\(w)**"
        case 1: return "*\(w)*"
        case 2: return "`\(w)`"
        default: return w
        }
    }

    static func line(_ rng: inout SplitMix64) -> String {
        (0..<Int.random(in: 1...6, using: &rng)).map { _ in inline(&rng) }.joined(separator: " ")
    }

    /// A Markdown document of paragraphs, headings, lists, quotes, tables, rules and code, separated by blank lines.
    static func document(_ rng: inout SplitMix64) -> String {
        (0..<Int.random(in: 1...6, using: &rng)).map { _ -> String in
            switch Int.random(in: 0..<9, using: &rng) {
            case 0: return "# " + line(&rng)
            case 1: return "- " + line(&rng) + "\n- " + line(&rng)
            case 2: return "> " + line(&rng)
            case 3: return "| \(word(&rng)) | \(word(&rng)) |\n|---|---|\n| \(word(&rng)) | \(word(&rng)) |"
            case 4: return "---"
            case 5: return "```\n" + (0..<Int.random(in: 1...3, using: &rng)).map { _ in word(&rng) }.joined(separator: " ") + "\n```"
            default: return line(&rng)
            }
        }.joined(separator: "\n\n")
    }

    /// A query for `text` (the searched text): a word, a few characters, or a piece of the text (with its block
    /// breaks turned into spaces, to try matches across blocks).
    static func query(in text: String, _ rng: inout SplitMix64) -> String {
        switch Int.random(in: 0..<4, using: &rng) {
        case 0: return word(&rng)
        case 1:
            let pool = Array("abcxeéÉñ1_ .-")
            return String((0..<Int.random(in: 1...3, using: &rng)).map { _ in pool.randomElement(using: &rng)! })
        default:
            let units = Array(text.replacingOccurrences(of: "\n", with: " "))
            guard !units.isEmpty else { return word(&rng) }
            let start = Int.random(in: 0..<units.count, using: &rng)
            let length = Int.random(in: 1...min(12, units.count - start), using: &rng)
            return String(units[start..<(start + length)])
        }
    }

    /// A regular expression both JavaScript (`u`, `m`) and ICU read the same way.
    static func pattern(_ rng: inout SplitMix64) -> String {
        let atoms = ["a", "b", "c", "e", "é", "x", "t", ".", "[a-c]", "\\d", "[^ ]"]
        var out = ""
        if Int.random(in: 0..<6, using: &rng) == 0 { out += "^" }
        for _ in 0..<Int.random(in: 1...3, using: &rng) {
            out += atoms.randomElement(using: &rng)!
            switch Int.random(in: 0..<5, using: &rng) {
            case 0: out += "*"
            case 1: out += "+"
            case 2: out += "?"
            default: break
            }
        }
        if Int.random(in: 0..<6, using: &rng) == 0 { out += "$" }
        return out
    }

    /// A regular expression for the modes (6.4) over text of letters, digits, `_`, `-`, `.` and spaces, greedy only,
    /// read the same way by JavaScript (`u`, `m`) and ICU: its matches can run into or stop short of a word
    /// character, so the mode has to look around them. Sometimes two alternatives, neither of which can match
    /// empty, so that the mode has to go around the whole expression.
    static func modePattern(_ rng: inout SplitMix64) -> String {
        let atoms = ["a", "b", "A", "é", "1", "_", "-", " ", ".", "\\.", "\\d", "[ab]", "[^ ]", "[a-b]", "[_-]"]
        func atom(optional: Bool) -> String {
            atoms.randomElement(using: &rng)! + (optional ? ["", "", "*", "+", "?"] : ["", "+"]).randomElement(using: &rng)!
        }
        if Int.random(in: 0..<4, using: &rng) == 0 {
            let branches = (0..<2).map { _ in atom(optional: false) + (Bool.random(using: &rng) ? atom(optional: true) : "") }
            return branches.joined(separator: "|")
        }
        var out = Int.random(in: 0..<8, using: &rng) == 0 ? "^" : ""
        for _ in 0..<Int.random(in: 1...3, using: &rng) { out += atom(optional: true) }
        if Int.random(in: 0..<8, using: &rng) == 0 { out += "$" }
        return out
    }

    /// A query of brackets, quantifiers and letters, often not a valid regular expression on its own (6.5), and
    /// sometimes one that the brackets of a mode would close.
    static func bracketQuery(_ rng: inout SplitMix64) -> String {
        let pieces = ["(", ")", "[", "]", "{", "}", "c", "a", "|", "?", "*", "+", "\\", "^", "$", "-", "(?:", "(?=", "(?!", "(?<=", "(?<!", ")(", "[}c", "\\d", "x{2}", "{2,1}"]
        return (0..<Int.random(in: 1...4, using: &rng)).map { _ in pieces.randomElement(using: &rng)! }.joined()
    }
}
