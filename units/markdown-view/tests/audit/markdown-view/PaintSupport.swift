import AppKit
import Foundation
import Testing
import WebKit
import MarkdownViewContract
import MarkdownView

// Helpers for the evidence of markdown-view#6.12 only: what is painted, measured in a picture of the page.
// The page sits in a window that is ordered on screen without becoming the key window (so it takes no keyboard
// focus), because WebKit updates CSS highlights late or never in a web view that is in no window. Every wait polls
// snapshots with a deadline.

/// 8 levels per colour channel: the allowed difference between a painted colour and the colour a clause names,
/// for the small differences colour conversion makes between the page and the picture read here (sRGB).
nonisolated let paintTolerance = 8

nonisolated struct RGB: Equatable, CustomStringConvertible {
    let r: Int, g: Int, b: Int
    static let currentMatch = RGB(r: 255, g: 200, b: 0)
    func distance(to o: RGB) -> Int { max(abs(r - o.r), abs(g - o.g), abs(b - o.b)) }
    var description: String { "rgb(\(r), \(g), \(b))" }
}

/// A picture of the page, read as sRGB bytes at one pixel per point.
nonisolated struct Pixels {
    let width: Int
    let height: Int
    let data: [UInt8]

    func rgb(_ x: Int, _ y: Int) -> RGB {
        let i = (min(max(y, 0), height - 1) * width + min(max(x, 0), width - 1)) * 4
        return RGB(r: Int(data[i]), g: Int(data[i + 1]), b: Int(data[i + 2]))
    }

    /// The pixels strictly inside `r` (one point in from each side), as ranges of columns and rows.
    private func inside(_ r: Occurrence) -> (x: Range<Int>, y: Range<Int>) {
        let x0 = max(0, Int((r.x).rounded(.up)) + 1), x1 = min(width, Int((r.x + r.w).rounded(.down)) - 1)
        let y0 = max(0, Int((r.y).rounded(.up)) + 1), y1 = min(height, Int((r.y + r.h).rounded(.down)) - 1)
        return (x0..<max(x0, x1), y0..<max(y0, y1))
    }

    /// The share of the pixels inside `r` within `tolerance` of `colour`.
    func fraction(in r: Occurrence, near colour: RGB, tolerance: Int = paintTolerance) -> Double {
        let area = inside(r)
        let total = area.x.count * area.y.count
        guard total > 0 else { return 0 }
        var hits = 0
        for y in area.y { for x in area.x where rgb(x, y).distance(to: colour) <= tolerance { hits += 1 } }
        return Double(hits) / Double(total)
    }

    /// The share of the pixels inside `r` that differ from `background` by more than 100 levels in some channel:
    /// the text itself.
    func ink(in r: Occurrence, background: RGB) -> Double {
        let area = inside(r)
        let total = area.x.count * area.y.count
        guard total > 0 else { return 0 }
        var hits = 0
        for y in area.y { for x in area.x where rgb(x, y).distance(to: background) > 100 { hits += 1 } }
        return Double(hits) / Double(total)
    }

    /// The colours around `r` on its own line, as the backgrounds a match there lies on: the colour most pixels have
    /// in the strip of 4 points just left of it (2 points away), and in the same strip just right of it.
    func surroundings(of r: Occurrence) -> [RGB] {
        let left = Occurrence(x: r.x - 7, y: r.y, w: 4 + 2, h: r.h)
        let right = Occurrence(x: r.x + r.w + 1, y: r.y, w: 4 + 2, h: r.h)
        return [left, right].compactMap { dominant(in: $0) }
    }

    /// The colour most pixels inside `r` have.
    func dominant(in r: Occurrence) -> RGB? {
        let area = inside(r)
        var counts: [Int: Int] = [:]
        for y in area.y { for x in area.x { let c = rgb(x, y); counts[(c.r << 16) | (c.g << 8) | c.b, default: 0] += 1 } }
        guard let best = counts.max(by: { $0.value < $1.value })?.key else { return nil }
        return RGB(r: best >> 16, g: (best >> 8) & 255, b: best & 255)
    }
}

/// Where a match lies, in the view's coordinates (points from its top left).
nonisolated struct Occurrence: Decodable {
    let x: Double, y: Double, w: Double, h: Double
}

nonisolated struct Occurrences: Decodable {
    let rects: [Occurrence]
    let height: Double
}

/// What a match should be painted as.
nonisolated enum ExpectedPaint: CustomStringConvertible {
    case current, pale, none
    var description: String {
        switch self {
        case .current: "#FFC800"
        case .pale: "rgba(255, 200, 0, 0.35) over the page's background"
        case .none: "no yellow"
        }
    }
}

/// What the colours of 6.9 read as in a plain paragraph, in this window and appearance, measured in the same run.
nonisolated struct PaintReference {
    let currentShare: Double
    let paleShare: Double
    let pale: RGB
    let background: RGB
    /// How far the measured pale colour is from the computed blend over the background (each channel), so the
    /// same offset is allowed on any other background.
    let offset: (r: Int, g: Int, b: Int)

    /// rgba(255, 200, 0, 0.35) over `background`, as this window paints it.
    func pale(over background: RGB) -> RGB {
        RGB(r: Int((0.35 * 255 + 0.65 * Double(background.r)).rounded()) + offset.r,
            g: Int((0.35 * 200 + 0.65 * Double(background.g)).rounded()) + offset.g,
            b: Int((0.65 * Double(background.b)).rounded()) + offset.b)
    }
}

@MainActor final class PaintRig {
    let rig: PageRig
    let window: NSWindow

    /// A page in a window of 900 x 700 points, ordered on screen but never made key.
    static func make(dark: Bool = false) async -> PaintRig {
        let rig = await PageRig.make()
        let window = AuditWindows.make(CGRect(x: 60, y: 60, width: 900, height: 700))
        window.contentView = rig.page.webView
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.orderFrontRegardless()
        return PaintRig(rig: rig, window: window)
    }

    private init(rig: PageRig, window: NSWindow) {
        self.rig = rig
        self.window = window
    }

    func close() {
        window.orderOut(nil)
        window.close()
    }

    /// A picture of the whole view, 1 pixel to the point, in sRGB.
    func snapshot() async throws -> Pixels {
        let web = rig.page.webView
        let width = Int(web.bounds.width), height = Int(web.bounds.height)
        let configuration = WKSnapshotConfiguration()
        configuration.rect = web.bounds
        configuration.snapshotWidth = NSNumber(value: width)
        configuration.afterScreenUpdates = true
        let image = try await web.takeSnapshot(configuration: configuration)
        var proposed = CGRect(origin: .zero, size: image.size)
        let picture = try #require(image.cgImage(forProposedRect: &proposed, context: nil, hints: nil), "instrument fault: the snapshot has no bitmap")
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.interpolationQuality = .none
            context.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        try #require(drawn, "instrument fault: could not make a bitmap context")
        return Pixels(width: width, height: height, data: data)
    }

    /// Where each occurrence of `needle` (letter case ignored) in a text node of `#document` lies in the view, in
    /// document order, which is the order of the matches of a literal search for it.
    func occurrences(of needle: String) async throws -> Occurrences {
        try await rig.value("""
            const needle = \(PageRig.literal(needle)).toLowerCase();
            const walker = document.createTreeWalker(document.getElementById('document'), NodeFilter.SHOW_TEXT);
            const rects = [];
            for (let n = walker.nextNode(); n; n = walker.nextNode()) {
              const lower = n.data.toLowerCase();
              for (let from = 0; ; ) {
                const i = lower.indexOf(needle, from);
                if (i < 0) break;
                const r = document.createRange(); r.setStart(n, i); r.setEnd(n, i + needle.length);
                const b = r.getClientRects()[0];
                rects.push(b ? {x: b.left, y: b.top, w: b.width, h: b.height} : {x: -1, y: -1, w: 0, h: 0});
                from = i + needle.length;
              }
            }
            return {rects, height: window.innerHeight};
            """, as: Occurrences.self)
    }

    private func fits(_ r: Occurrence, _ height: Double) -> Bool { r.w > 0 && r.y >= 0 && r.y + r.h <= height }

    /// Measures the colours of 6.9 in a plain paragraph: the first of two matches is current, the second not. Fails
    /// as an instrument fault when they don't read as the clause names them.
    func reference(for needle: String) async throws -> PaintReference {
        await rig.show("\(needle)\n\n\(needle)")
        let found = await rig.find(needle)
        try #require(found == MarkdownFindResult(count: 2, current: 0, error: nil), "instrument fault: the reference paragraphs gave \(found), expected 2 matches, current 0")
        var measured: PaintReference?
        var last = "no snapshot yet"
        _ = await waitFor("instrument", "the reference matches to paint as the colours of 6.9", timeout: 8) {
            guard let info = try? await self.occurrences(of: needle), info.rects.count == 2,
                  self.fits(info.rects[0], info.height), self.fits(info.rects[1], info.height),
                  let pixels = try? await self.snapshot() else { return false }
            let background = pixels.rgb(2, Int(info.rects[1].y + info.rects[1].h / 2))
            let pale = RGB(r: Int((0.35 * 255 + 0.65 * Double(background.r)).rounded()),
                           g: Int((0.35 * 200 + 0.65 * Double(background.g)).rounded()),
                           b: Int((0.65 * Double(background.b)).rounded()))
            guard let paleSeen = pixels.dominant(in: info.rects[1]), let currentSeen = pixels.dominant(in: info.rects[0]) else { return false }
            last = "current reads \(currentSeen), the other match \(paleSeen), expected \(RGB.currentMatch) and about \(pale) on \(background)"
            guard currentSeen.distance(to: .currentMatch) <= paintTolerance, paleSeen.distance(to: pale) <= 12 else { return false }
            measured = PaintReference(currentShare: pixels.fraction(in: info.rects[0], near: .currentMatch),
                                      paleShare: pixels.fraction(in: info.rects[1], near: paleSeen),
                                      pale: paleSeen, background: background,
                                      offset: (paleSeen.r - pale.r, paleSeen.g - pale.g, paleSeen.b - pale.b))
            return true
        }
        let reference = try #require(measured, "instrument fault: the reference matches in a plain paragraph never read as 6.9's colours (\(last))")
        try #require(reference.currentShare >= 0.4 && reference.paleShare >= 0.4, "instrument fault: the reference matches' colours cover too little of their boxes: \(reference)")
        return reference
    }

    /// Polls pictures of the page until every occurrence of `needle` is painted as `expected(index)` says, or
    /// `timeout` passes; returns what is still wrong, one line for each match, or nothing.
    func verify(needle: String, count: Int, reference: PaintReference, timeout: Double = 6,
                expected: (Int) -> ExpectedPaint) async throws -> [String] {
        let deadline = ContinuousClock.now + .milliseconds(Int(timeout * 1000))
        var wrong: [Int: String] = [:]
        repeat {
            wrong = [:]
            var todo = Array(0..<count)
            while !todo.isEmpty {
                var info = try await occurrences(of: needle)
                if info.rects.count != count {
                    return ["instrument fault: the page holds \(info.rects.count) occurrences of \(needle.debugDescription), the search found \(count)"]
                }
                var visible = todo.filter { fits(info.rects[$0], info.height) }
                if visible.isEmpty {
                    let r = info.rects[todo[0]]
                    await rig.run("window.scrollTo(0, window.scrollY + \(r.y - info.height / 3));")
                    await pause(80)
                    info = try await occurrences(of: needle)
                    visible = todo.filter { fits(info.rects[$0], info.height) }
                }
                guard !visible.isEmpty else {
                    wrong[todo[0]] = "match \(todo[0]) can't be brought into view"
                    todo.removeFirst()
                    continue
                }
                let pixels = try await snapshot()
                for i in visible {
                    let r = info.rects[i]
                    let current = pixels.fraction(in: r, near: .currentMatch)
                    // The pale colour lies over whatever background the match is on (a code block has its own), read
                    // from the same picture beside the match; either side's will do.
                    let around = pixels.surroundings(of: r)
                    let paleColours = around.map { reference.pale(over: $0) }
                    let pale = paleColours.map { pixels.fraction(in: r, near: $0) }.max() ?? 0
                    let paleName = paleColours.map(\.description).joined(separator: " or ")
                    switch expected(i) {
                    case .current:
                        if current < 0.5 * reference.currentShare { wrong[i] = "match \(i): expected #FFC800 behind it, got \(Int(current * 100))% of its box in that colour (a plain paragraph's match gives \(Int(reference.currentShare * 100))%) and \(Int(pale * 100))% in the pale colour" }
                    case .pale:
                        if pale < 0.5 * reference.paleShare { wrong[i] = "match \(i): expected \(paleName) (rgba(255, 200, 0, 0.35) over the background beside it) behind it, got \(Int(pale * 100))% of its box in that colour (a plain paragraph's match gives \(Int(reference.paleShare * 100))%) and \(Int(current * 100))% in #FFC800" }
                    case .none:
                        let ink = pixels.ink(in: r, background: reference.background)
                        if ink < 0.02 { wrong[i] = "instrument fault: match \(i)'s box shows no text (ink \(Int(ink * 100))%)" }
                        else if current >= 0.02 || pale >= 0.02 { wrong[i] = "match \(i): expected no yellow behind it, got \(Int(current * 100))% in #FFC800 and \(Int(pale * 100))% in the pale colour" }
                    }
                }
                todo.removeAll { visible.contains($0) }
            }
            if wrong.isEmpty { return [] }
            await pause(80)
        } while ContinuousClock.now < deadline
        return wrong.sorted { $0.key < $1.key }.map(\.value)
    }
}
