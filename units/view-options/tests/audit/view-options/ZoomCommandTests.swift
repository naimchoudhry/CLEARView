import Testing
import Foundation
import ViewOptionsContract
import ViewOptions

/// Sets `stored`, runs `act`, and checks zoom and ViewZoom.
private func expectResult(_ stored: Double, _ expected: Double, clause: String, _ act: (any ViewZoomControlling) -> Void,
                          sourceLocation: SourceLocation = #_sourceLocation) {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: stored)
    act(z)
    #expect(near(z.zoom, expected), "clause \(clause): from \(stored) expected \(expected), got \(z.zoom)", sourceLocation: sourceLocation)
    #expect(near(storedZoom(s) ?? -1, expected), "clause \(clause): from \(stored) expected ViewZoom \(expected), got \(String(describing: storedZoom(s)))", sourceLocation: sourceLocation)
}

// MARK: 2.1

// clear-clause: view-options#2.1
@Test("view-options#2.1: Zoom In from each level moves to the next level, 300% stays")
func zoomInFromLevels() {
    let levels = ViewOptionsOracle.levels
    for (i, level) in levels.enumerated() {
        expectResult(level, levels[min(i + 1, levels.count - 1)], clause: "2.1") { $0.zoomIn() }
    }
}

// clear-clause: view-options#2.1
@Test("view-options#2.1: Example 1.0 -> 1.1; 1.13 -> 1.25; 2.5 -> 3.0; 3.0 -> 3.0")
func zoomInExample() {
    for (from, to) in [(1.0, 1.1), (1.13, 1.25), (2.5, 3.0), (3.0, 3.0)] {
        expectResult(from, to, clause: "2.1") { $0.zoomIn() }
    }
}

// clear-clause: view-options#2.1
@Test("view-options#2.1: boundary, a level within 0.001 above is skipped, one further is taken")
func zoomInTolerance() {
    expectResult(0.8991, 1.0, clause: "2.1") { $0.zoomIn() }   // 0.9 is 0.0009 above: skipped
    expectResult(0.8985, 0.9, clause: "2.1") { $0.zoomIn() }   // 0.9 is 0.0015 above: taken
    expectResult(1.0991, 1.25, clause: "2.1") { $0.zoomIn() }  // 1.1 is 0.0009 above: skipped
    expectResult(1.0985, 1.1, clause: "2.1") { $0.zoomIn() }
    expectResult(2.9991, 3.0, clause: "2.1") { $0.zoomIn() }   // none: 300%
    expectResult(2.9985, 3.0, clause: "2.1") { $0.zoomIn() }
}

// clear-clause: view-options#2.1
@Test("view-options#2.1: property, Zoom In is the oracle's level and never lowers a zoom in range")
func zoomInProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 300 {
        let start = randomZoom(&rng)
        let z = makeZoom(s, stored: start)
        z.zoomIn()
        let expected = ViewOptionsOracle.zoomIn(start)
        #expect(near(z.zoom, expected), "clause 2.1: from \(start) expected \(expected), got \(z.zoom), seed \(seed)")
        #expect(z.zoom >= start - 1e-12, "clause 2.1: from \(start) Zoom In lowered the zoom to \(z.zoom), seed \(seed)")
    }
}

// MARK: 2.2

// clear-clause: view-options#2.2
@Test("view-options#2.2: Zoom Out from each level moves to the previous level, 70% stays")
func zoomOutFromLevels() {
    let levels = ViewOptionsOracle.levels
    for (i, level) in levels.enumerated() {
        expectResult(level, levels[max(i - 1, 0)], clause: "2.2") { $0.zoomOut() }
    }
}

// clear-clause: view-options#2.2
@Test("view-options#2.2: Example 1.0 -> 0.9; 1.13 -> 1.1; 0.8 -> 0.7; 0.7 -> 0.7")
func zoomOutExample() {
    for (from, to) in [(1.0, 0.9), (1.13, 1.1), (0.8, 0.7), (0.7, 0.7)] {
        expectResult(from, to, clause: "2.2") { $0.zoomOut() }
    }
}

// clear-clause: view-options#2.2
@Test("view-options#2.2: boundary, a level within 0.001 below is skipped, one further is taken")
func zoomOutTolerance() {
    expectResult(1.0009, 0.9, clause: "2.2") { $0.zoomOut() }   // 1.0 is 0.0009 below: skipped
    expectResult(1.0015, 1.0, clause: "2.2") { $0.zoomOut() }   // 1.0 is 0.0015 below: taken
    expectResult(0.8009, 0.7, clause: "2.2") { $0.zoomOut() }
    expectResult(0.8015, 0.8, clause: "2.2") { $0.zoomOut() }
    expectResult(0.7009, 0.7, clause: "2.2") { $0.zoomOut() }   // none: 70%
    expectResult(0.7015, 0.7, clause: "2.2") { $0.zoomOut() }
}

// clear-clause: view-options#2.2
@Test("view-options#2.2: property, Zoom Out is the oracle's level and never raises a zoom in range")
func zoomOutProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 300 {
        let start = randomZoom(&rng)
        let z = makeZoom(s, stored: start)
        z.zoomOut()
        let expected = ViewOptionsOracle.zoomOut(start)
        #expect(near(z.zoom, expected), "clause 2.2: from \(start) expected \(expected), got \(z.zoom), seed \(seed)")
        #expect(z.zoom <= start + 1e-12, "clause 2.2: from \(start) Zoom Out raised the zoom to \(z.zoom), seed \(seed)")
    }
}

// clear-clause: view-options#2.1, view-options#2.2
@Test("view-options#2.2: property, Zoom In then Zoom Out (and the reverse) returns to a level")
func zoomRoundTripProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 100 {
        let i = Int.random(in: 0 ..< ViewOptionsOracle.levels.count, using: &rng)
        let level = ViewOptionsOracle.levels[i]
        let z = makeZoom(s, stored: level)
        if i < ViewOptionsOracle.levels.count - 1 {
            z.zoomIn(); z.zoomOut()
            #expect(near(z.zoom, level), "clause 2.1/2.2: In then Out from \(level) expected \(level), got \(z.zoom), seed \(seed)")
        }
        z.setZoom(level)
        if i > 0 {
            z.zoomOut(); z.zoomIn()
            #expect(near(z.zoom, level), "clause 2.1/2.2: Out then In from \(level) expected \(level), got \(z.zoom), seed \(seed)")
        }
    }
}

// MARK: 2.3

// clear-clause: view-options#2.3
@Test("view-options#2.3: Example 2.5 -> 1.0; 1.0 -> 1.0; 0.999 -> 1.0")
func actualSizeExample() {
    for from in [2.5, 1.0, 0.999] {
        expectResult(from, 1.0, clause: "2.3") { $0.actualSize() }
    }
}

// clear-clause: view-options#2.3
@Test("view-options#2.3: property, Actual Size sets exactly 100% from any zoom")
func actualSizeProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 200 {
        let z = makeZoom(s, stored: randomZoom(&rng))
        z.actualSize()
        #expect(z.zoom == 1.0, "clause 2.3: expected exactly 1.0, got \(z.zoom), seed \(seed)")
        #expect(storedZoom(s) == 1.0, "clause 2.3: expected ViewZoom exactly 1.0, got \(String(describing: storedZoom(s))), seed \(seed)")
    }
}

// MARK: 2.4

// clear-clause: view-options#2.4
@Test("view-options#2.4: Example 3.0 in false out true; 0.7 in true out false; 2.9995 in false")
func canZoomExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    var z = makeZoom(s, stored: 3.0)
    #expect(!z.canZoomIn && z.canZoomOut, "clause 2.4: at 3.0 expected in false / out true, got \(z.canZoomIn) / \(z.canZoomOut)")
    z = makeZoom(s, stored: 0.7)
    #expect(z.canZoomIn && !z.canZoomOut, "clause 2.4: at 0.7 expected in true / out false, got \(z.canZoomIn) / \(z.canZoomOut)")
    z = makeZoom(s, stored: 2.9995)
    #expect(!z.canZoomIn, "clause 2.4: at 2.9995 expected canZoomIn false, got \(z.canZoomIn)")
}

// clear-clause: view-options#2.4
@Test("view-options#2.4: boundary, 0.001 either side of 300% and 70%")
func canZoomBoundaries() {
    let s = DefaultsSuite(); defer { s.remove() }
    for (stored, expected) in [(2.9985, true), (2.9991, false), (3.0, false)] {
        let z = makeZoom(s, stored: stored)
        #expect(z.canZoomIn == expected, "clause 2.4: at \(stored) expected canZoomIn \(expected), got \(z.canZoomIn)")
    }
    for (stored, expected) in [(0.7015, true), (0.7009, false), (0.7, false)] {
        let z = makeZoom(s, stored: stored)
        #expect(z.canZoomOut == expected, "clause 2.4: at \(stored) expected canZoomOut \(expected), got \(z.canZoomOut)")
    }
}

// clear-clause: view-options#2.4
@Test("view-options#2.4: property, canZoomIn and canZoomOut agree with the oracle")
func canZoomProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 300 {
        let stored = Bool.random(using: &rng) ? randomZoom(&rng) : [0.7, 3.0, 2.9995, 0.7005].randomElement(using: &rng)!
        let z = makeZoom(s, stored: stored)
        #expect(z.canZoomIn == ViewOptionsOracle.canZoomIn(stored), "clause 2.4: at \(stored) expected canZoomIn \(ViewOptionsOracle.canZoomIn(stored)), got \(z.canZoomIn), seed \(seed)")
        #expect(z.canZoomOut == ViewOptionsOracle.canZoomOut(stored), "clause 2.4: at \(stored) expected canZoomOut \(ViewOptionsOracle.canZoomOut(stored)), got \(z.canZoomOut), seed \(seed)")
    }
}

// MARK: 2.5

// clear-clause: view-options#2.5
@Test("view-options#2.5: Example zoomIn + and =, zoomOut -, actualSize 0, no other alternates")
func zoomCommandKeysExample() {
    #expect(ZoomCommand.zoomIn.keyEquivalent == "+", "clause 2.5: expected zoomIn key +, got \(ZoomCommand.zoomIn.keyEquivalent)")
    #expect(ZoomCommand.zoomIn.alternateKeyEquivalent == "=", "clause 2.5: expected zoomIn alternate =, got \(String(describing: ZoomCommand.zoomIn.alternateKeyEquivalent))")
    #expect(ZoomCommand.zoomOut.keyEquivalent == "-", "clause 2.5: expected zoomOut key -, got \(ZoomCommand.zoomOut.keyEquivalent)")
    #expect(ZoomCommand.zoomOut.alternateKeyEquivalent == nil, "clause 2.5: expected no zoomOut alternate, got \(String(describing: ZoomCommand.zoomOut.alternateKeyEquivalent))")
    #expect(ZoomCommand.actualSize.keyEquivalent == "0", "clause 2.5: expected actualSize key 0, got \(ZoomCommand.actualSize.keyEquivalent)")
    #expect(ZoomCommand.actualSize.alternateKeyEquivalent == nil, "clause 2.5: expected no actualSize alternate, got \(String(describing: ZoomCommand.actualSize.alternateKeyEquivalent))")
}

// clear-clause: view-options#2.5
@Test("view-options#2.5: Must the menu commands are Zoom In, Zoom Out, Actual Size in that order")
func zoomCommandOrder() {
    #expect(ZoomCommand.allCases == [.zoomIn, .zoomOut, .actualSize], "clause 2.5: expected [zoomIn, zoomOut, actualSize], got \(ZoomCommand.allCases)")
    let titles = ZoomCommand.allCases.map(\.title)
    #expect(titles == ["Zoom In", "Zoom Out", "Actual Size"], "clause 2.5: expected titles Zoom In, Zoom Out, Actual Size, got \(titles)")
}

// clear-clause: view-options#2.5
// clear-needs: app
@Test("view-options#2.5: Must the View menu begins with Zoom In (+), Zoom Out, Actual Size, always enabled, ⌘= also zooms in",
      .disabled("NOT RUN: needs app: open View menu; the first three items are Zoom In ⌘+, Zoom Out ⌘−, Actual Size ⌘0, all enabled, at 300% and 70% too (zoom stays); ⌘= zooms in"))
func zoomMenuInRunningApp() {}

// clear-clause: view-options#2.5
// clear-needs: app
@Test("view-options#2.5: Must not need a viewer window, or show a second Zoom In item for ⌘=",
      .disabled("NOT RUN: needs app: close all viewer windows, the View menu zoom items still work; the menu has one Zoom In item only"))
func zoomMenuMustNotInRunningApp() {}

// clear-clause: view-options#2.5
// clear-needs: app
@Test("view-options#2.5: Example in the running app, at 100% ⌘= and ⌘+ each zoom to 110%; at 300% ⌘+ stays",
      .disabled("NOT RUN: needs app: press ⌘= then ⌘+ at 100% (each gives 110%, resetting between); at 300% press ⌘+ and see 300%"))
func zoomShortcutsInRunningApp() {}

// MARK: 2.6

// clear-clause: view-options#2.6
// clear-needs: app
@Test("view-options#2.6: Must the toolbar has Zoom Out then Zoom In buttons with the right symbols, help tags, disabled at limits",
      .disabled("NOT RUN: needs app: toolbar group Zoom: Zoom Out (textformat.size.smaller) then Zoom In (textformat.size.larger); help tags \"Zoom Out (⌘−) — currently N%\" and \"Zoom In (⌘+) — currently N%\"; each disabled at its limit"))
func zoomButtonsInRunningApp() {}

// clear-clause: view-options#2.6
// clear-needs: app
@Test("view-options#2.6: Must not show a stale percentage after the zoom changes",
      .disabled("NOT RUN: needs app: change the zoom by menu, button and pinch; hover each button; the help tags show the new percentage each time"))
func zoomHelpTagsNotStale() {}

// clear-clause: view-options#2.6
// clear-needs: app
@Test("view-options#2.6: Example in the running app, at 125% Zoom In reads \"Zoom In (⌘+) — currently 125%\"; at 70% Zoom Out is disabled",
      .disabled("NOT RUN: needs app: set 125% and hover Zoom In; set 70% and see Zoom Out disabled"))
func zoomButtonsExampleInRunningApp() {}
