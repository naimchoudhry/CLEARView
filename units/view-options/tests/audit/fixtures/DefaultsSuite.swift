import Foundation

/// A fresh `UserDefaults` suite for one test, named by a path in a temporary folder of its own so that its file never
/// lands in `~/Library/Preferences`. Call `remove()` (in a `defer`) when the test ends: it removes the folder.
final class DefaultsSuite {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("clear-audit-defaults-\(UUID().uuidString)", isDirectory: true)
    let name: String
    let defaults: UserDefaults

    init() {
        try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        name = dir.appendingPathComponent("suite").path
        defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
    }

    func remove() {
        defaults.removePersistentDomain(forName: name)
        try? FileManager.default.removeItem(at: dir)
    }
}

func near(_ a: Double, _ b: Double, _ tolerance: Double = 1e-9) -> Bool {
    abs(a - b) <= tolerance
}
