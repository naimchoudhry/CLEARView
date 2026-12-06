import Foundation

/// A fresh `UserDefaults` suite for one test. Call `remove()` (in a `defer`) when the test ends.
final class DefaultsSuite {
    let name = "clear.audit.view-options.\(UUID().uuidString)"
    let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
    }

    func remove() {
        defaults.removePersistentDomain(forName: name)
    }
}

func near(_ a: Double, _ b: Double, _ tolerance: Double = 1e-9) -> Bool {
    abs(a - b) <= tolerance
}
