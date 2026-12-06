import Testing
import Foundation
import ViewOptionsContract
import ViewOptions

private func makePinch(_ zoom: any ViewZoomControlling) -> any PinchToZooming {
    ViewOptionsUnit.makePinchToZoom(zoom: zoom)
}

/// Runs the events and returns each returned factor.
@discardableResult
private func run(_ pinch: any PinchToZooming, _ events: [(PinchPhase, Double)]) -> [Double] {
    events.map { pinch.handleMagnify(phase: $0.0, magnification: $0.1) }
}

/// A pinch starting at `start`, ending with the last event; returns the stored zoom.
private func settled(from start: Double, _ events: [(PinchPhase, Double)]) -> Double {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: start)
    run(makePinch(z), events)
    return z.zoom
}

// MARK: 3.1

// clear-clause: view-options#3.1
// clear-needs: app
@Test("view-options#3.1: Must the pinch handles magnify events itself in every window and zooms as 3.2 to 3.4 say",
      .disabled("NOT RUN: needs app: pinch on the trackpad over a page, the guide and Version History; the zoom changes in every window"))
func pinchHandledInRunningApp() {}

// clear-clause: view-options#3.1
// clear-needs: app
@Test("view-options#3.1: Must not let a web view magnify its page by itself",
      .disabled("NOT RUN: needs app: pinch over a page; the web view's own magnification stays 1 (no native zoom)"))
func webViewDoesNotMagnifyInRunningApp() {}

// clear-clause: view-options#3.1
// clear-needs: app
@Test("view-options#3.1: Example in the running app, pinching over a page zooms every page; magnification stays 1",
      .disabled("NOT RUN: needs app: pinch over a page; every page changes zoom, the web views' magnification stays 1"))
func pinchExampleInRunningApp() {}

// MARK: 3.2

// clear-clause: view-options#3.2
@Test("view-options#3.2: Example start 1.0, events +0.1 (.began) and +0.1 (.changed) -> factor 1.21")
func pinchTwoEventsExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: 1.0)
    let f = run(makePinch(z), [(.began, 0.1), (.changed, 0.1)])
    #expect(near(f[0], 1.1), "clause 3.2: expected first factor 1.1, got \(f[0])")
    #expect(near(f[1], 1.21), "clause 3.2: expected factor 1.21, got \(f[1])")
}

// clear-clause: view-options#3.2
@Test("view-options#3.2: Example start 2.5, event +0.5 (.began) -> factor 1.2 (300%)")
func pinchClampUpExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let f = run(makePinch(makeZoom(s, stored: 2.5)), [(.began, 0.5)])
    #expect(near(f[0], 1.2), "clause 3.2: expected factor 1.2, got \(f[0])")
}

// clear-clause: view-options#3.2
@Test("view-options#3.2: Example start 1.0, event -0.5 (.began) -> factor 0.7")
func pinchClampDownExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let f = run(makePinch(makeZoom(s, stored: 1.0)), [(.began, -0.5)])
    #expect(near(f[0], 0.7), "clause 3.2: expected factor 0.7, got \(f[0])")
}

// clear-clause: view-options#3.2
@Test("view-options#3.2: boundary, factors just inside and just outside the 70% and 300% limits")
func pinchClampBoundaries() {
    let cases: [(start: Double, m: Double, factor: Double)] = [
        (2.5, 0.19, 1.19), (2.5, 0.2, 1.2), (2.5, 0.21, 1.2),
        (1.0, -0.29, 0.71), (1.0, -0.3, 0.7), (1.0, -0.31, 0.7),
        (3.0, 0.1, 1.0), (0.7, -0.1, 1.0), (0.7, 0.1, 1.1), (3.0, -0.1, 0.9),
    ]
    for c in cases {
        let s = DefaultsSuite(); defer { s.remove() }
        let f = run(makePinch(makeZoom(s, stored: c.start)), [(.began, c.m)])
        #expect(near(f[0], c.factor), "clause 3.2: start \(c.start) +\(c.m) expected factor \(c.factor), got \(f[0])")
    }
}

// clear-clause: view-options#3.2
@Test("view-options#3.2: Must a pinch takes the stored zoom as its start, each new pinch from the new zoom")
func pinchStartIsStoredZoom() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: 2.0)
    let pinch = makePinch(z)
    let f1 = run(pinch, [(.began, 0.5)])
    #expect(near(f1[0], 1.5), "clause 3.2: from stored 2.0 expected factor 1.5, got \(f1[0])")
    pinch.handleMagnify(phase: .ended, magnification: 0.0)
    #expect(near(z.zoom, 3.0), "clause 3.2: expected 3.0 stored after the pinch, got \(z.zoom)")
    let f2 = run(pinch, [(.began, -0.5)])
    #expect(near(f2[0], 0.5), "clause 3.2: second pinch from 3.0 expected factor 0.5, got \(f2[0])")
    pinch.handleMagnify(phase: .ended, magnification: 0.0)
    #expect(near(z.zoom, 1.5), "clause 3.2: second pinch expected 1.5 stored, got \(z.zoom)")
}

// clear-clause: view-options#3.2
@Test("view-options#3.2: Must any event while no pinch is in progress starts one, and .began always restarts")
func pinchImplicitAndRestart() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: 1.0)
    let pinch = makePinch(z)
    let first = pinch.handleMagnify(phase: .changed, magnification: 0.1)
    #expect(near(first, 1.1), "clause 3.2: a .changed event with no pinch expected factor 1.1, got \(first)")
    #expect(pinch.isPinching, "clause 3.2: expected a pinch in progress after the first event")
    pinch.handleMagnify(phase: .changed, magnification: 0.1)
    let restarted = pinch.handleMagnify(phase: .began, magnification: 0.2)
    #expect(near(restarted, 1.2), "clause 3.2: a .began event expected factor 1.2 (restart), got \(restarted)")
    #expect(z.zoom == 1.0, "clause 3.2: expected nothing stored before the pinch ends, got \(z.zoom)")
}

// clear-clause: view-options#3.2, view-options#3.4, view-options#1.3
@Test("view-options#3.2: property, pinch sequences agree with the oracle and never leave 0.7...3.0")
func pinchSequenceProperty() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: randomZoom(&rng))
    let pinch = makePinch(z)
    var oracle = PinchOracle()
    for round in 0 ..< 150 {
        let start = z.zoom
        let count = Int.random(in: 0 ... 8, using: &rng)
        var events: [(PinchPhase, Double)] = [(.began, 0)]
        for _ in 0 ..< count { events.append((.changed, 0)) }
        events.append((Bool.random(using: &rng) ? .ended : .cancelled, 0))
        for i in events.indices {
            let m = Int.random(in: 0 ..< 8, using: &rng) == 0
                ? Double.random(in: -0.9 ... 2.0, using: &rng) : Double.random(in: -0.4 ... 0.4, using: &rng)
            events[i].1 = m
            let expected = oracle.event(events[i].0, m, storedZoom: z.zoom)
            let factor = pinch.handleMagnify(phase: events[i].0, magnification: m)
            #expect(near(factor, expected.factor), "clause 3.2: round \(round) event \(i) \(events[i].0) \(m) expected factor \(expected.factor), got \(factor), seed \(seed)")
            if let settledZoom = expected.settled {
                #expect(near(z.zoom, settledZoom), "clause 3.4: round \(round) expected stored \(settledZoom), got \(z.zoom), seed \(seed)")
                #expect((0.7 ... 3.0).contains(z.zoom), "clause 1.3: round \(round) pinch left zoom \(z.zoom) outside 0.7...3.0, seed \(seed)")
                #expect(abs(z.zoom * 100 - (z.zoom * 100).rounded()) < 1e-6, "clause 3.4: round \(round) stored a fraction of a percentage, \(z.zoom), seed \(seed)")
            } else {
                #expect(z.zoom == start, "clause 3.3: round \(round) event \(i) changed the stored zoom from \(start) to \(z.zoom) mid-pinch, seed \(seed)")
            }
        }
    }
}

// MARK: 3.3

// clear-clause: view-options#3.3
@Test("view-options#3.3: Example during a pinch, ViewZoom stays at the start value")
func pinchDoesNotStoreDuringPinch() {
    let s = DefaultsSuite(); defer { s.remove() }
    let z = makeZoom(s, stored: 1.25)
    let pinch = makePinch(z)
    for (phase, m) in [(PinchPhase.began, 0.3), (.changed, 0.2), (.changed, -0.4)] {
        pinch.handleMagnify(phase: phase, magnification: m)
        #expect(storedZoom(s) == 1.25, "clause 3.3: expected ViewZoom 1.25 during the pinch, got \(String(describing: storedZoom(s)))")
        #expect(z.zoom == 1.25, "clause 3.3: expected zoom 1.25 during the pinch, got \(z.zoom)")
    }
}

// clear-clause: view-options#3.3
// clear-needs: app
@Test("view-options#3.3: Must the pages magnify as images about the pinch point, laid out again only when the pinch ends",
      .disabled("NOT RUN: needs app: pinch over a page; the page scales smoothly about the fingers without reflowing, and relays out when they lift"))
func pinchMagnifiesInRunningApp() {}

// clear-clause: view-options#3.3
// clear-needs: app
@Test("view-options#3.3: Example in the running app, the page grows and shrinks smoothly and settles at the new zoom",
      .disabled("NOT RUN: needs app: pinch out and in; the page follows the fingers and settles at the new zoom when they lift"))
func pinchSettlesInRunningApp() {}

// clear-clause: view-options#3.3
// clear-needs: app
@Test("view-options#3.3: Must magnify within each web view's own frame, about the pinch point, or the nearest point of the page when the pinch isn't over it",
      .disabled("NOT RUN: needs app (contract gap: the web views are not reachable through the contract): with two pages side by side, pinch over one page and see it grow about the fingers, not leaving its frame and not covering the other page; pinch over the other page, then over empty space beside or between pages, and see each page grow about the point of itself nearest the fingers"))
func pinchMagnifiesWithinFramesInRunningApp() {}

// MARK: 3.4

// clear-clause: view-options#3.4
// clear-needs: app
@Test("view-options#3.4: Must leave each web view as it was before the pinch, not magnified and not clipped when it wasn't before",
      .disabled("NOT RUN: needs app (contract gap: the web views are not reachable through the contract): pinch in, lift, wait for the new zoom; each page's own magnification is 1, nothing is cut off at the page's edges or under the toolbar, and it looks as before apart from the zoom; repeat after a pinch cancelled by switching apps, and with a window whose page was clipped by a sidebar or the window edge before"))
func webViewsRestoredInRunningApp() {}

// clear-clause: view-options#3.4
@Test("view-options#3.4: Example start 1.0, factor 1.21 -> setZoom(1.21), once, at the end")
func pinchStoresOnceAtEnd() {
    let spy = SpyZoom(zoom: 1.0)
    let pinch = makePinch(spy)
    pinch.handleMagnify(phase: .began, magnification: 0.1)
    pinch.handleMagnify(phase: .changed, magnification: 0.1)
    #expect(spy.setCalls.isEmpty, "clause 3.4: expected no setZoom during the pinch, got \(spy.setCalls)")
    let f = pinch.handleMagnify(phase: .ended, magnification: 0.0)
    #expect(near(f, 1.21), "clause 3.4: expected returned factor 1.21, got \(f)")
    #expect(spy.setCalls.count == 1, "clause 3.4: expected setZoom once, got \(spy.setCalls)")
    #expect(spy.setCalls.first.map { near($0, 1.21) } == true, "clause 3.4: expected setZoom(1.21), got \(spy.setCalls)")
}

// clear-clause: view-options#3.4
@Test("view-options#3.4: Example factor 0.97 -> 1.0; 1.03 -> 1.0; 1.05 -> 1.05; 1.234 -> 1.23")
func pinchSnapExamples() {
    for (m, expected) in [(-0.03, 1.0), (0.03, 1.0), (0.05, 1.05), (0.234, 1.23)] {
        let result = settled(from: 1.0, [(.began, m), (.ended, 0)])
        #expect(near(result, expected), "clause 3.4: factor \(1 + m) expected \(expected), got \(result)")
    }
}

// clear-clause: view-options#3.4
@Test("view-options#3.4: Example a cancelled pinch also stores its zoom")
func cancelledPinchStores() {
    let result = settled(from: 1.0, [(.began, 0.1), (.cancelled, 0.1)])
    #expect(near(result, 1.21), "clause 3.4: expected the cancelled pinch to store 1.21, got \(result)")
}

// clear-clause: view-options#3.4
@Test("view-options#3.4: boundary, 0.04 either side of 100% (0.9601/1.0399 snap, 0.959/1.041 do not)")
func pinchSnapBoundary() {
    let cases: [(m: Double, expected: Double)] = [
        (0.0399, 1.0), (0.041, 1.04), (-0.0399, 1.0), (-0.041, 0.96),
        (0.0001, 1.0), (0.0, 1.0),
    ]
    for c in cases {
        let result = settled(from: 1.0, [(.began, c.m), (.ended, 0)])
        #expect(near(result, c.expected), "clause 3.4: factor \(1 + c.m) expected \(c.expected), got \(result)")
    }
}

// clear-clause: view-options#3.4
@Test("view-options#3.4: the snap is to 100% of the zoom, not of the start")
func pinchSnapIsAbsolute() {
    #expect(near(settled(from: 2.0, [(.began, -0.5), (.ended, 0)]), 1.0), "clause 3.4: 2.0 x 0.5 expected 1.0")
    #expect(near(settled(from: 0.9, [(.began, 0.1), (.ended, 0)]), 1.0), "clause 3.4: 0.9 x 1.1 expected 1.0 (0.99 is within 0.04)")
    #expect(near(settled(from: 1.5, [(.began, -0.01), (.ended, 0)]), 1.49), "clause 3.4: 1.5 x 0.99 expected 1.49")
}

// clear-clause: view-options#3.4
@Test("view-options#3.4: Must not store a fraction of a percentage, or leave the limits")
func pinchStoresWholePercentages() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    for _ in 0 ..< 200 {
        let start = randomZoom(&rng)
        let m = Double.random(in: -0.9 ... 2.0, using: &rng)
        let result = settled(from: start, [(.began, m), (.ended, 0)])
        #expect(abs(result * 100 - (result * 100).rounded()) < 1e-6, "clause 3.4: start \(start) m \(m) stored \(result), a fraction of a percentage, seed \(seed)")
        #expect((0.7 ... 3.0).contains(result), "clause 3.4: start \(start) m \(m) stored \(result) outside the limits, seed \(seed)")
    }
}

// clear-clause: view-options#3.4
// clear-needs: app
@Test("view-options#3.4: Must not leave the pages magnified after the pinch",
      .disabled("NOT RUN: needs app: pinch, lift the fingers; once laid out at the new zoom the page shows no leftover scaling (text sharp, no offset)"))
func pagesNotLeftMagnifiedInRunningApp() {}

// MARK: 3.5

// clear-clause: view-options#3.5
@Test("view-options#3.5: Example false before a pinch, true after .began, false within half a second after .ended")
func isPinchingLifecycle() async throws {
    let s = DefaultsSuite(); defer { s.remove() }
    let pinch = makePinch(makeZoom(s, stored: 1.0))
    #expect(!pinch.isPinching, "clause 3.5: expected isPinching false before any pinch")
    pinch.handleMagnify(phase: .began, magnification: 0.1)
    #expect(pinch.isPinching, "clause 3.5: expected isPinching true after .began")
    pinch.handleMagnify(phase: .changed, magnification: 0.1)
    #expect(pinch.isPinching, "clause 3.5: expected isPinching true after .changed")
    pinch.handleMagnify(phase: .ended, magnification: 0.0)
    try await expectStopsPinching(pinch, "ended")
}

// clear-clause: view-options#3.5
@Test("view-options#3.5: a cancelled pinch also stops within half a second, and a new pinch starts it again")
func isPinchingAfterCancel() async throws {
    let s = DefaultsSuite(); defer { s.remove() }
    let pinch = makePinch(makeZoom(s, stored: 1.0))
    pinch.handleMagnify(phase: .began, magnification: 0.1)
    pinch.handleMagnify(phase: .cancelled, magnification: 0.0)
    try await expectStopsPinching(pinch, "cancelled")
    pinch.handleMagnify(phase: .began, magnification: 0.1)
    #expect(pinch.isPinching, "clause 3.5: expected isPinching true again after a new .began")
    pinch.handleMagnify(phase: .ended, magnification: 0.0)
}

/// Checks the clause's two edges after a pinch's ending event: `isPinching` is still true when `handleMagnify` has
/// returned (the pages aren't laid out yet), and false no later than half a second after that. No slack beyond the
/// clause's half second: the clock starts after the ending event returns, and the first reading that is false is
/// compared with 0.5 s, polling every 5 ms.
private func expectStopsPinching(_ pinch: any PinchToZooming, _ how: String) async throws {
    #expect(pinch.isPinching, "clause 3.5: expected isPinching still true right after the .\(how) event was handled, got false")
    let clock = ContinuousClock()
    let start = clock.now
    var elapsed = Duration.zero
    while pinch.isPinching, elapsed <= .milliseconds(600) {
        try await Task.sleep(for: .milliseconds(5))
        elapsed = clock.now - start
    }
    #expect(!pinch.isPinching, "clause 3.5: isPinching never became false after .\(how) (waited \(elapsed))")
    #expect(elapsed <= .milliseconds(500), "clause 3.5: expected isPinching false within 0.5 s of the .\(how) event, first seen false after \(elapsed)")
}
