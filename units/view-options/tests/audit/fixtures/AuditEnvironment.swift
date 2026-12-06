import Foundation

/// What the machine running the evidence provides. `CLEAR_PROVIDES` is a comma-separated list (for example
/// "display,app"); when it is unset, everything is provided.
nonisolated enum AuditEnvironment {
    static func provides(_ need: String) -> Bool {
        guard let value = ProcessInfo.processInfo.environment["CLEAR_PROVIDES"] else { return true }
        return value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.contains(need)
    }
}
