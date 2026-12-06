import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract

// Requirement 10.8: fitting a tab's title to the room the tab has (`fittedTabTitle`, `tabTitleWidth`). The model's
// titles are in TabsTests. "Width in characters" is the measure `{ Double($0.count) }`.

nonisolated private func count(_ text: String) -> Double { TabTitleOracle.countMeasure(text) }
private let longTitle = "specs/viewer-window/requirements.md"

private func fit(_ title: String, _ width: Double, measure: (String) -> Double = count(_:)) -> String {
    ViewerWindowUnit.fittedTabTitle(title, width: width, measure: measure)
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: fittedTabTitle: the whole title, else …/ and the names that fit, else … and the end of the holding folder's name, else the file's name alone")
func fitExamples() {
    #expect(longTitle.count == 35, "instrument fault: expected the example title to be 35 characters, got \(longTitle.count)")
    let cases: [(Double, String)] = [(35, longTitle), (31, "…/viewer-window/requirements.md"), (30, "…viewer-window/requirements.md"),
                                     (20, "…dow/requirements.md"), (17, "…/requirements.md"), (16, "requirements.md"), (10, "requirements.md")]
    for (width, expected) in cases {
        let actual = fit(longTitle, width)
        #expect(actual == expected, "clause 10.8: width \(width): expected \(expected), got \(actual)")
    }
    for title in ["No File", "a.md"] {
        let actual = fit(title, 2)
        #expect(actual == title, "clause 10.8: \(title) with width 2: expected the same title, got \(actual)")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: fittedTabTitle: a deeper title keeps at least the holding folder and the file, then the end of the folder's name")
func fitDeltaExamples() {
    let title = "specs/viewer-window/deltas/CV-1-add.md"
    let cases: [(Double, String)] = [(34, "…/viewer-window/deltas/CV-1-add.md"), (33, "…/deltas/CV-1-add.md"), (20, "…/deltas/CV-1-add.md"),
                                     (19, "…deltas/CV-1-add.md")]
    for (width, expected) in cases {
        let actual = fit(title, width)
        #expect(actual == expected, "clause 10.8: \(title) with width \(width): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: fittedTabTitle: a title fits when its measure equals the room, and each step gives way a point below")
func fitBoundaries() {
    let cases: [(Double, String)] = [(35, longTitle), (34.5, "…/viewer-window/requirements.md"), (34, "…/viewer-window/requirements.md"),
                                     (31, "…/viewer-window/requirements.md"), (30.5, "…viewer-window/requirements.md"), (30, "…viewer-window/requirements.md"),
                                     (29, "…iewer-window/requirements.md"), (19.5, "…ow/requirements.md"), (18, "…w/requirements.md"),
                                     (17.5, "…/requirements.md"), (17, "…/requirements.md"), (16.5, "requirements.md"),
                                     (0, "requirements.md"), (-5, "requirements.md")]
    for (width, expected) in cases {
        let actual = fit(longTitle, width)
        #expect(actual == expected, "clause 10.8: width \(width): expected \(expected), got \(actual)")
    }
    // Three folders: whole names from the end while at least two names (the holding folder and the file) are kept.
    let deep = "a/bb/ccc/dddd.md"
    let deepCases: [(Double, String)] = [(16, deep), (15, "…/ccc/dddd.md"), (13, "…/ccc/dddd.md"), (12, "…ccc/dddd.md"), (11, "…cc/dddd.md"),
                                         (9, "…/dddd.md"), (8, "dddd.md")]
    for (width, expected) in deepCases {
        let actual = fit(deep, width)
        #expect(actual == expected, "clause 10.8: \(deep) with width \(width): expected \(expected), got \(actual)")
    }
    // One folder: no "…/" step of whole names, as it would keep fewer than the holding folder and the file.
    let one = "viewer-window/requirements.md"
    let oneCases: [(Double, String)] = [(29, one), (28, "…ewer-window/requirements.md"), (17, "…/requirements.md"), (16, "requirements.md")]
    for (width, expected) in oneCases {
        let actual = fit(one, width)
        #expect(actual == expected, "clause 10.8: \(one) with width \(width): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: a title with no folder in it shows whole, whatever the width")
func fitNoFolder() {
    for title in ["a.md", "requirements.md", "No File"] {
        for width in [-10.0, 0, 2, 5, 100] {
            let actual = fit(title, width)
            #expect(actual == title, "clause 10.8: \(title) with width \(width): expected the same title, got \(actual)")
        }
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: Must not: the file's name is never cut or left out, nor any folder's name but the holding folder's")
func fitNeverCuts() {
    // 25 characters: …/viewer-window/requirements.md is 31, so only the end of viewer-window stays.
    let actual = fit(longTitle, 25)
    #expect(actual == "…r-window/requirements.md", "clause 10.8: width 25: expected …r-window/requirements.md, got \(actual)")
    #expect(!actual.contains("specs"), "clause 10.8: width 25: expected no part of specs, got \(actual)")
    for title in [longTitle, "specs/viewer-window/deltas/CV-1-add.md", "a/bb/ccc/dddd.md"] {
        let file = TabTitleOracle.names(title).last!
        for width in stride(from: -2.0, through: 45.0, by: 0.5) {
            let result = fit(title, width)
            #expect(TabTitleOracle.isLegalForm(result, of: title), "clause 10.8: \(title) with width \(width): expected a whole title, whole names, the holding folder's end and the file, or the file alone, got \(result)")
            #expect(result.hasSuffix(file), "clause 10.8: \(title) with width \(width): expected the file's name \(file) whole at the end, got \(result)")
        }
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: property: the title fitted to any width is the longest form that fits, as the clause words it")
func fitProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 108)
    let alphabet = Array("abcxyzXYZ0189-_ .éimlW")
    let measures: [(String, @Sendable (String) -> Double)] = [("characters", TabTitleOracle.countMeasure), ("proportional", TabTitleOracle.proportionalMeasure)]
    for round in 0..<300 {
        let parts = (0..<Int.random(in: 1...6, using: &rng)).map { _ in
            String((0..<Int.random(in: 1...12, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! })
        }
        let title = parts.joined(separator: "/")
        let (measureName, measure) = measures[round % 2]
        let full = measure(title)
        let width = Double.random(in: -2...(full + 4), using: &rng)
        let expected = TabTitleOracle.fitted(title, width: width, measure: measure)
        let actual = fit(title, width, measure: measure)
        let note = "round \(round), \(measureName), title \(title), width \(width) \(seedNote(rng))"
        #expect(actual == expected, "clause 10.8: \(note): expected \(expected), got \(actual)")
        // Must not: cut or leave out the file's name, or cut a folder's name but the holding folder's.
        #expect(TabTitleOracle.isLegalForm(actual, of: title), "clause 10.8: \(note): expected one of the clause's forms, got \(actual)")
        #expect(actual.hasSuffix(parts.last!), "clause 10.8: \(note): expected the file's name whole at the end, got \(actual)")
        if full <= width || parts.count == 1 { #expect(actual == title, "clause 10.8: \(note): expected the whole title, got \(actual)") }
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: fuzz: any title and width never crash the fitting or break the clause")
func fitFuzz() {
    var rng = SplitMix64.fromEnvironment(offset: 1080)
    let junk = ["", "/", "//", "a//b", "a/", "/a", "…/", "…/x", "😀/😀.md", "a\u{0}b/c", "日本語/ファイル.md", " / ", String(repeating: "x/", count: 300) + "y.md", String(repeating: "z", count: 600)]
    let widths = [-1e9, -1, 0, 0.5, 1, 7, 48, 852, 1e9, Double.infinity, -Double.infinity]
    for round in 0..<300 {
        let title = junk.randomElement(using: &rng)!
        let width = Bool.random(using: &rng) ? widths.randomElement(using: &rng)! : Double.random(in: 0...80, using: &rng)
        let actual = fit(title, width)
        let note = "round \(round), title \(title.prefix(40)), width \(width) \(seedNote(rng))"
        if Double(title.count) <= width { #expect(actual == title, "clause 10.8: \(note): expected the whole title, got \(actual)") }
        let shown = actual.hasPrefix("…") ? String(actual.dropFirst()) : actual
        #expect(title.hasSuffix(shown), "clause 10.8: \(note): expected the end of the title, got \(actual)")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: tabTitleWidth: an equal share of the tabs' width, or all of it with no tabs, less 48 points")
func roomExamples() {
    let cases: [(Int, Double)] = [(3, 252), (1, 852), (0, 852)]
    for (tabCount, expected) in cases {
        let actual = ViewerWindowUnit.tabTitleWidth(tabsWidth: 900, tabCount: tabCount)
        #expect(actual == expected, "clause 10.8: tabTitleWidth(900, \(tabCount)): expected \(expected), got \(actual)")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: property: tabTitleWidth is the tabs' width divided by the tab count (1 for none), less 48")
func roomProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1081)
    for round in 0..<200 {
        let tabCount = Int.random(in: 0...20, using: &rng)
        let tabsWidth = Double(max(tabCount, 1)) * 48 + Double.random(in: 0...3000, using: &rng)
        let expected = TabTitleOracle.room(tabsWidth: tabsWidth, tabCount: tabCount)
        let actual = ViewerWindowUnit.tabTitleWidth(tabsWidth: tabsWidth, tabCount: tabCount)
        #expect(abs(actual - expected) < 1e-9, "clause 10.8: round \(round): tabTitleWidth(\(tabsWidth), \(tabCount)): expected \(expected), got \(actual) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: tabTitleWidth: a share of 48 points or less leaves a room of 0 or less")
func roomSmallShare() {
    for (tabsWidth, tabCount) in [(48.0, 1), (30, 1), (0, 1), (96, 2), (100, 3), (0, 0)] {
        let actual = ViewerWindowUnit.tabTitleWidth(tabsWidth: tabsWidth, tabCount: tabCount)
        #expect(actual <= 0, "clause 10.8: tabTitleWidth(\(tabsWidth), \(tabCount)): expected 0 or less, got \(actual)")
    }
}

// clear-clause: viewer-window#10.8
@Test("viewer-window#10.8: a folder's title fits as a file's does, its own name in place of the file's name")
func fitFolderTitle() {
    let title = "specs/viewer-window"
    #expect(title.count == 19, "instrument fault: expected the example title to be 19 characters, got \(title.count)")
    let cases: [(Double, String)] = [(19, title), (18, "…ecs/viewer-window"), (15, "…/viewer-window"), (14, "viewer-window"), (3, "viewer-window")]
    for (width, expected) in cases {
        let actual = fit(title, width)
        #expect(actual == expected, "clause 10.8: \(title) with width \(width): expected \(expected), got \(actual)")
    }
}
