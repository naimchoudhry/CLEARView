import Testing
import Foundation
import ViewOptionsContract
import ViewOptions

private func makeAppearance(_ s: DefaultsSuite, stored: String? = nil, recorder: ApplyRecorder = ApplyRecorder())
    -> any AppAppearanceControlling
{
    if let stored { s.defaults.set(stored, forKey: storedAppearanceKey) }
    return ViewOptionsUnit.makeAppearance(defaults: s.defaults) { recorder.calls.append($0) }
}

// MARK: 4.1

// clear-clause: view-options#4.1
@Test("view-options#4.1: Must three choices On, System Default and Off")
func threeChoices() {
    #expect(Set(AppAppearance.allCases) == [.dark, .system, .light], "clause 4.1: expected dark, system, light, got \(AppAppearance.allCases)")
    #expect(AppAppearance.allCases.count == 3, "clause 4.1: expected 3 choices, got \(AppAppearance.allCases.count)")
}

// clear-clause: view-options#4.1
@Test("view-options#4.1: Example setAppearance(.dark) -> apply receives .dark once, appearance .dark")
func setDarkExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let recorder = ApplyRecorder()
    let a = makeAppearance(s, recorder: recorder)
    let before = recorder.calls.count
    a.setAppearance(.dark)
    let received = Array(recorder.calls.dropFirst(before))
    #expect(received == [.dark], "clause 4.1: expected apply to receive [dark], got \(received)")
    #expect(a.appearance == .dark, "clause 4.1: expected appearance dark, got \(a.appearance)")
}

// clear-clause: view-options#4.1
@Test("view-options#4.1: Must every choice is applied once, as given, in any order (property)")
func everyChoiceApplied() {
    let seed = AuditSeed.make(); var rng = SplitMix64(seed: seed)
    let s = DefaultsSuite(); defer { s.remove() }
    let recorder = ApplyRecorder()
    let a = makeAppearance(s, recorder: recorder)
    for _ in 0 ..< 100 {
        let choice = AppAppearance.allCases.randomElement(using: &rng)!
        let before = recorder.calls.count
        a.setAppearance(choice)
        let received = Array(recorder.calls.dropFirst(before))
        #expect(received == [choice], "clause 4.1: set \(choice) expected apply [\(choice)], got \(received), seed \(seed)")
        #expect(a.appearance == choice, "clause 4.1: set \(choice) expected appearance \(choice), got \(a.appearance), seed \(seed)")
    }
}

// clear-clause: view-options#4.1
// clear-needs: app
@Test("view-options#4.1: Must not apply a choice to the front window only",
      .disabled("NOT RUN: needs app: with two viewer windows, the guide and the open panel, a choice changes all of them at once"))
func appearanceNotFrontOnlyInRunningApp() {}

// clear-clause: view-options#4.1
// clear-needs: app
@Test("view-options#4.1: Example in the running app, choosing On in one window turns every window dark",
      .disabled("NOT RUN: needs app: choose On in one window; every window, the guide and the open panel turn dark, and the pages' colours follow"))
func darkEverywhereInRunningApp() {}

// MARK: 4.2

// clear-clause: view-options#4.2
@Test("view-options#4.2: Example dark -> .dark; missing -> .system; sepia -> .system")
func storedAppearanceExamples() {
    let s = DefaultsSuite(); defer { s.remove() }
    #expect(makeAppearance(s).appearance == .system, "clause 4.2: missing expected system")
    for (raw, expected) in [("dark", AppAppearance.dark), ("sepia", .system)] {
        let a = makeAppearance(s, stored: raw)
        #expect(a.appearance == expected, "clause 4.2: stored \(raw) expected \(expected), got \(a.appearance)")
    }
}

// clear-clause: view-options#4.2
@Test("view-options#4.2: stored values dark, system, light are read, anything else is System Default")
func storedAppearanceValues() {
    let s = DefaultsSuite(); defer { s.remove() }
    let cases: [(String, AppAppearance)] = [
        ("dark", .dark), ("system", .system), ("light", .light),
        ("Dark", .system), ("LIGHT", .system), ("", .system), (" dark", .system), ("on", .system),
    ]
    for (raw, expected) in cases {
        let a = makeAppearance(s, stored: raw)
        #expect(a.appearance == expected, "clause 4.2: stored \"\(raw)\" expected \(expected), got \(a.appearance)")
    }
    s.defaults.set(7, forKey: storedAppearanceKey)
    #expect(ViewOptionsUnit.makeAppearance(defaults: s.defaults, apply: { _ in }).appearance == .system, "clause 4.2: a non-string value expected system")
}

// clear-clause: view-options#4.2
@Test("view-options#4.2: Example setAppearance(.light) -> AppAppearance \"light\"")
func storeLightExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    makeAppearance(s).setAppearance(.light)
    let stored = s.defaults.string(forKey: storedAppearanceKey)
    #expect(stored == "light", "clause 4.2: expected \"light\", got \(String(describing: stored))")
}

// clear-clause: view-options#4.2
@Test("view-options#4.2: each choice is stored under AppAppearance as its raw value and read back after a relaunch")
func storeEachChoice() {
    #expect(AppAppearance.key == "AppAppearance", "clause 4.2: expected key AppAppearance, got \(AppAppearance.key)")
    let s = DefaultsSuite(); defer { s.remove() }
    for (choice, raw) in [(AppAppearance.dark, "dark"), (.system, "system"), (.light, "light")] {
        makeAppearance(s).setAppearance(choice)
        #expect(s.defaults.string(forKey: storedAppearanceKey) == raw, "clause 4.2: \(choice) expected stored \(raw), got \(String(describing: s.defaults.string(forKey: storedAppearanceKey)))")
        #expect(makeAppearance(s).appearance == choice, "clause 4.2: expected \(choice) after relaunch")
    }
}

// MARK: 4.3

// clear-clause: view-options#4.3
@Test("view-options#4.3: Example AppAppearance light; applyStoredAppearance() -> apply receives .light")
func applyStoredExample() {
    let s = DefaultsSuite(); defer { s.remove() }
    let recorder = ApplyRecorder()
    let a = makeAppearance(s, stored: "light", recorder: recorder)
    let before = recorder.calls.count
    a.applyStoredAppearance()
    let received = Array(recorder.calls.dropFirst(before))
    #expect(received == [.light], "clause 4.3: expected apply to receive [light], got \(received)")
}

// clear-clause: view-options#4.3
@Test("view-options#4.3: Must the stored choice is applied, a missing or unknown one as System Default")
func applyStoredEachChoice() {
    let s = DefaultsSuite(); defer { s.remove() }
    for (raw, expected) in [("dark", AppAppearance.dark), ("system", .system), ("light", .light), ("sepia", .system)] {
        let recorder = ApplyRecorder()
        let a = makeAppearance(s, stored: raw, recorder: recorder)
        let before = recorder.calls.count
        a.applyStoredAppearance()
        let received = Array(recorder.calls.dropFirst(before))
        #expect(received == [expected], "clause 4.3: stored \(raw) expected apply [\(expected)], got \(received)")
    }
    s.defaults.removeObject(forKey: storedAppearanceKey)
    let recorder = ApplyRecorder()
    let a = makeAppearance(s, recorder: recorder)
    let before = recorder.calls.count
    a.applyStoredAppearance()
    #expect(Array(recorder.calls.dropFirst(before)) == [.system], "clause 4.3: missing expected apply [system], got \(recorder.calls)")
}

// clear-clause: view-options#4.3
// clear-needs: app
@Test("view-options#4.3: Must the stored choice is applied before any window or the open panel appears",
      .disabled("NOT RUN: needs app: launch with each choice stored; the first window and the open panel appear already in that appearance, with no flash"))
func appliedBeforeWindowsInRunningApp() {}

// clear-clause: view-options#4.3
// clear-needs: app
@Test("view-options#4.3: Example in the running app, with On stored and the system light, the first window opens dark",
      .disabled("NOT RUN: needs app: store On, set the system to light, launch; the first window opens dark"))
func firstWindowDarkInRunningApp() {}

// MARK: 4.4

// clear-clause: view-options#4.4
@Test("view-options#4.4: Example system symbol and the three titles")
func appearanceSymbolAndTitles() {
    #expect(AppAppearance.system.symbol == "circle.lefthalf.filled", "clause 4.4: expected circle.lefthalf.filled, got \(AppAppearance.system.symbol)")
    #expect(AppAppearance.dark.title == "On", "clause 4.4: expected On, got \(AppAppearance.dark.title)")
    #expect(AppAppearance.light.title == "Off", "clause 4.4: expected Off, got \(AppAppearance.light.title)")
    #expect(AppAppearance.system.title == "System Default", "clause 4.4: expected System Default, got \(AppAppearance.system.title)")
}

// clear-clause: view-options#4.4
@Test("view-options#4.4: Must the symbols are moon.fill, circle.lefthalf.filled and sun.max")
func appearanceSymbols() {
    #expect(AppAppearance.dark.symbol == "moon.fill", "clause 4.4: expected moon.fill, got \(AppAppearance.dark.symbol)")
    #expect(AppAppearance.system.symbol == "circle.lefthalf.filled", "clause 4.4: expected circle.lefthalf.filled, got \(AppAppearance.system.symbol)")
    #expect(AppAppearance.light.symbol == "sun.max", "clause 4.4: expected sun.max, got \(AppAppearance.light.symbol)")
}

// clear-clause: view-options#4.4
// clear-needs: app
@Test("view-options#4.4: Must the toolbar Dark Mode menu shows the current symbol, help tag \"Dark Mode: <choice>\" and a check beside the current choice",
      .disabled("NOT RUN: needs app: toolbar Dark Mode menu lists On, System Default, Off with a check beside the current one; its symbol and help tag follow each choice"))
func darkModeMenuInRunningApp() {}

// clear-clause: view-options#4.4
// clear-needs: app
@Test("view-options#4.4: Example in the running app, under System Default the menu shows the half-filled circle and \"Dark Mode: System Default\"",
      .disabled("NOT RUN: needs app: choose System Default; hover the toolbar menu: half-filled circle, help tag Dark Mode: System Default"))
func darkModeMenuExampleInRunningApp() {}

// MARK: 4.5

// clear-clause: view-options#4.5
@Test("view-options#4.5: Must the choices are On, System Default, Off in that order")
func appearanceOrder() {
    #expect(AppAppearance.allCases == [.dark, .system, .light], "clause 4.5: expected [dark, system, light], got \(AppAppearance.allCases)")
    let titles = AppAppearance.allCases.map(\.title)
    #expect(titles == ["On", "System Default", "Off"], "clause 4.5: expected On, System Default, Off, got \(titles)")
}

// clear-clause: view-options#4.5
// clear-needs: app
@Test("view-options#4.5: Must the View menu's Dark Mode submenu holds On, System Default, Off with the current one checked, and does what the toolbar menu does",
      .disabled("NOT RUN: needs app: View > Dark Mode lists On, System Default, Off in that order, the current one checked; choosing one changes every window like the toolbar menu"))
func darkModeSubmenuInRunningApp() {}

// clear-clause: view-options#4.5
// clear-needs: app
@Test("view-options#4.5: Must not need a viewer window to be open",
      .disabled("NOT RUN: needs app: close all viewer windows; View > Dark Mode is still enabled and works"))
func darkModeSubmenuNeedsNoWindowInRunningApp() {}

// clear-clause: view-options#4.5
// clear-needs: app
@Test("view-options#4.5: Example in the running app, with only the guide open, View > Dark Mode > Off turns the guide light",
      .disabled("NOT RUN: needs app: open only the guide, choose View > Dark Mode > Off; the guide turns light"))
func guideLightInRunningApp() {}
