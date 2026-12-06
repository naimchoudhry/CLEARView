import Testing
import Foundation
import ViewOptionsContract
import ViewOptions

// MARK: 1.1

// clear-clause: view-options#1.1
@Test("view-options#1.1: one zoom, stored as a Double under ViewZoom and remembered across launches")
func zoomStoredAndRemembered() {
    let s = DefaultsSuite(); defer { s.remove() }
    #expect(ViewZoomSettings.key == "ViewZoom", "clause 1.1: expected key ViewZoom, got \(ViewZoomSettings.key)")
    let z = ViewOptionsUnit.makeZoom(defaults: s.defaults)
    z.setZoom(1.5)
    let stored = storedZoom(s)
    #expect(stored == 1.5, "clause 1.1: expected a Double 1.5 under ViewZoom, got \(String(describing: stored))")
    let relaunched = ViewOptionsUnit.makeZoom(defaults: s.defaults)
    #expect(relaunched.zoom == 1.5, "clause 1.1: expected 1.5 after relaunch, got \(relaunched.zoom)")
}

// clear-clause: view-options#1.1
@Test("view-options#1.1: Must not keep a zoom per window, tab or document (zooms sharing defaults always agree)")
func noPerWindowZoom() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    let zooms = (0 ..< 5).map { _ in makeZoom(s) }
    var expected = 1.0
    for step in 0 ..< 300 {
        let op = randomOp(&rng)
        perform(op, on: zooms.randomElement(using: &rng)!)
        expected = ViewOptionsOracle.apply(op, to: expected)
        for (i, z) in zooms.enumerated() {
            #expect(near(z.zoom, expected), "clause 1.1: step \(step) \(op), zoom \(i) expected \(expected), got \(z.zoom), seed \(seed)")
        }
    }
}

// clear-clause: view-options#1.1
@Test("view-options#1.1: zoomIn on one zoom shows 1.1 on the other and in ViewZoom")
func zoomInSharedExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let a = makeZoom(s), b = makeZoom(s)
    a.zoomIn()
    #expect(near(b.zoom, 1.1), "clause 1.1: expected the other zoom 1.1, got \(b.zoom)")
    #expect(near(storedZoom(s) ?? -1, 1.1), "clause 1.1: expected ViewZoom 1.1, got \(String(describing: storedZoom(s)))")
}

// clear-clause: view-options#1.1
// clear-needs: app
@Test("view-options#1.1: in the running app every window and the guide share the zoom, 150% survives a relaunch",
      .disabled("NOT RUN: needs app: zoom in one window and see every window and the guide at 110%; quit at 150%, relaunch, see 150%; Version History follows too"))
func zoomSharedInRunningApp() {}

// MARK: 1.2

// clear-clause: view-options#1.2
@Test("view-options#1.2: no stored zoom means 100%")
func missingZoomIsActualSize() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s)
    #expect(z.zoom == 1.0, "clause 1.2: expected 1.0 with nothing stored, got \(z.zoom)")
}

// clear-clause: view-options#1.2
@Test("view-options#1.2: Example missing -> 1.0, -2 -> 1.0, 0 -> 1.0, 1.37 -> 1.37")
func storedZoomExamples() {
    let s = DefaultsSuite(); defer { s.remove() }
    #expect(makeZoom(s).zoom == 1.0, "clause 1.2: missing expected 1.0")
    for (stored, expected) in [(-2.0, 1.0), (0.0, 1.0), (1.37, 1.37)] {
        let z = makeZoom(s, stored: stored)
        #expect(near(z.zoom, expected), "clause 1.2: stored \(stored) expected \(expected), got \(z.zoom)")
    }
}

// clear-clause: view-options#1.2
@Test("view-options#1.2: boundary, zero and negative give 1.0, the smallest positive values are kept")
func nonPositiveBoundary() {
    let s = DefaultsSuite(); defer { s.remove() }
    for stored in [-0.0, -1e-9, -Double.greatestFiniteMagnitude, -1.0] {
        let z = makeZoom(s, stored: stored)
        #expect(z.zoom == 1.0, "clause 1.2: stored \(stored) expected 1.0, got \(z.zoom)")
    }
    for stored in [0.001, 0.5, 0.7, 3.0] {
        let z = makeZoom(s, stored: stored)
        #expect(near(z.zoom, stored), "clause 1.2: stored \(stored) expected \(stored), got \(z.zoom)")
    }
}

// clear-clause: view-options#1.2
@Test("view-options#1.2: property, stored values read as the oracle says")
func storedValuesProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 200 {
        let stored = Double.random(in: -3 ... 6, using: &rng)
        let expected = ViewOptionsOracle.read(stored: stored)
        let z = makeZoom(s, stored: stored)
        #expect(near(z.zoom, expected), "clause 1.2: stored \(stored) expected \(expected), got \(z.zoom), seed \(seed)")
    }
}

// MARK: 1.3

// clear-clause: view-options#1.3
@Test("view-options#1.3: the levels are 70..300% as listed")
func levelsAreListed() {
    #expect(ViewZoomSettings.levels == ViewOptionsOracle.levels, "clause 1.3: expected \(ViewOptionsOracle.levels), got \(ViewZoomSettings.levels)")
    #expect(ViewZoomSettings.minimumZoom == 0.7, "clause 1.3: expected minimum 0.7, got \(ViewZoomSettings.minimumZoom)")
    #expect(ViewZoomSettings.maximumZoom == 3.0, "clause 1.3: expected maximum 3.0, got \(ViewZoomSettings.maximumZoom)")
}

// clear-clause: view-options#1.3
@Test("view-options#1.3: Example levels.first is 0.7 and levels.last is 3.0")
func levelsFirstAndLast() {
    #expect(ViewZoomSettings.levels.first == 0.7, "clause 1.3: expected first 0.7, got \(String(describing: ViewZoomSettings.levels.first))")
    #expect(ViewZoomSettings.levels.last == 3.0, "clause 1.3: expected last 3.0, got \(String(describing: ViewZoomSettings.levels.last))")
}

// clear-clause: view-options#1.3
@Test("view-options#1.3: Must not zoom below 70% or above 300% from a command (any command sequence)")
func commandsStayInRange() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    for run in 0 ..< 20 {
        let s = DefaultsSuite(); defer { s.remove() }
        let z = makeZoom(s, stored: randomZoom(&rng))
        for step in 0 ..< 60 {
            let op = randomOp(&rng)
            perform(op, on: z)
            #expect((0.7 ... 3.0).contains(z.zoom), "clause 1.3: run \(run) step \(step) \(op) left zoom \(z.zoom) outside 0.7...3.0, seed \(seed)")
        }
    }
}

// clear-clause: view-options#1.3
@Test("view-options#1.3: Zoom In from 300% and Zoom Out from 70% do not pass the limits")
func limitsHold() {
    let s = DefaultsSuite(); defer { s.remove() }
    let top = makeZoom(s, stored: 3.0)
    top.zoomIn()
    #expect(top.zoom == 3.0, "clause 1.3: expected 3.0 after Zoom In at 300%, got \(top.zoom)")
    let bottom = makeZoom(s, stored: 0.7)
    bottom.zoomOut()
    #expect(bottom.zoom == 0.7, "clause 1.3: expected 0.7 after Zoom Out at 70%, got \(bottom.zoom)")
}

// MARK: 1.4

// clear-clause: view-options#1.4
@Test("view-options#1.4: Example 1.0 100%, 0.7 70%, 1.125 113%, 1.25 125%, 1.234 123%")
func percentageExamples() {
    let s = DefaultsSuite(); defer { s.remove() }
    for (stored, expected) in [(1.0, "100%"), (0.7, "70%"), (1.125, "113%"), (1.25, "125%"), (1.234, "123%")] {
        let z = makeZoom(s, stored: stored)
        let text = z.percentageText()
        #expect(text == expected, "clause 1.4: zoom \(stored) expected \(expected), got \(text)")
    }
}

// clear-clause: view-options#1.4
@Test("view-options#1.4: halves round away from zero (exactly representable halves)")
func percentageHalves() {
    let s = DefaultsSuite(); defer { s.remove() }
    for (stored, expected) in [(0.875, "88%"), (1.375, "138%"), (2.625, "263%"), (1.625, "163%")] {
        let z = makeZoom(s, stored: stored)
        let text = z.percentageText()
        #expect(text == expected, "clause 1.4: zoom \(stored) expected \(expected), got \(text)")
    }
}

// clear-clause: view-options#1.4
@Test("view-options#1.4: property, whole percentage followed by % as the oracle says")
func percentageProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    for _ in 0 ..< 300 {
        let stored = randomZoom(&rng)
        let z = makeZoom(s, stored: stored)
        let text = z.percentageText()
        let expected = ViewOptionsOracle.percentage(stored)
        #expect(text == expected, "clause 1.4: zoom \(stored) expected \(expected), got \(text), seed \(seed)")
        #expect(text.hasSuffix("%") && Int(text.dropLast()) != nil, "clause 1.4: expected digits then %, got \(text), seed \(seed)")
    }
}

// MARK: 1.5

// clear-clause: view-options#1.5
@Test("view-options#1.5: Example setZoom(1.23) -> zoom 1.23, ViewZoom 1.23, 123%")
func setZoomExactExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s)
    z.setZoom(1.23)
    #expect(z.zoom == 1.23, "clause 1.5: expected zoom 1.23, got \(z.zoom)")
    #expect(storedZoom(s) == 1.23, "clause 1.5: expected ViewZoom 1.23, got \(String(describing: storedZoom(s)))")
    #expect(z.percentageText() == "123%", "clause 1.5: expected 123%, got \(z.percentageText())")
}

// clear-clause: view-options#1.5
@Test("view-options#1.5: Example 5 -> 3.0; 0.5, 0, -1 -> 0.7; infinity -> 3.0")
func setZoomClampExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s)
    for (given, expected) in [(5.0, 3.0), (0.5, 0.7), (0.0, 0.7), (-1.0, 0.7), (Double.infinity, 3.0)] {
        z.setZoom(given)
        #expect(z.zoom == expected, "clause 1.5: setZoom(\(given)) expected \(expected), got \(z.zoom)")
        #expect(storedZoom(s) == expected, "clause 1.5: setZoom(\(given)) expected ViewZoom \(expected), got \(String(describing: storedZoom(s)))")
    }
}

// clear-clause: view-options#1.5
@Test("view-options#1.5: Example zoom 1.5, setZoom(.nan) -> still 1.5")
func setZoomNaNExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: 1.5)
    z.setZoom(.nan)
    #expect(z.zoom == 1.5, "clause 1.5: expected 1.5 after NaN, got \(z.zoom)")
    #expect(storedZoom(s) == 1.5, "clause 1.5: expected ViewZoom 1.5 after NaN, got \(String(describing: storedZoom(s)))")
}

// clear-clause: view-options#1.5
@Test("view-options#1.5: boundary, both sides of 70% and 300%, and -infinity")
func setZoomBoundaries() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s)
    let cases: [(Double, Double)] = [
        (0.6999, 0.7), (0.7, 0.7), (0.7001, 0.7001),
        (2.9999, 2.9999), (3.0, 3.0), (3.0001, 3.0), (-Double.infinity, 0.7),
    ]
    for (given, expected) in cases {
        z.setZoom(given)
        #expect(z.zoom == expected, "clause 1.5: setZoom(\(given)) expected \(expected), got \(z.zoom)")
    }
}

// clear-clause: view-options#1.5
@Test("view-options#1.5: property, stored exactly within the limits, clamped outside, NaN ignored")
func setZoomProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s)
    var expected = 1.0
    for _ in 0 ..< 300 {
        let given: Double = Int.random(in: 0 ..< 10, using: &rng) == 0 ? .nan : Double.random(in: -2 ... 6, using: &rng)
        z.setZoom(given)
        expected = ViewOptionsOracle.apply(.set(given), to: expected)
        #expect(z.zoom == expected, "clause 1.5: setZoom(\(given)) expected \(expected), got \(z.zoom), seed \(seed)")
        if !given.isNaN {
            #expect(storedZoom(s) == expected, "clause 1.5: setZoom(\(given)) expected ViewZoom \(expected), got \(String(describing: storedZoom(s))), seed \(seed)")
        }
    }
}
