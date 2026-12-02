import Foundation

/// What the machine running the evidence provides: the comma-separated `CLEAR_PROVIDES`, everything when unset.
nonisolated enum AuditEnvironment {
    static func provides(_ need: String) -> Bool {
        guard let text = ProcessInfo.processInfo.environment["CLEAR_PROVIDES"] else { return true }
        return text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.contains(need)
    }
}
