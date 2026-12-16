import Foundation

nonisolated enum AuditEnvironment {
    /// True when `CLEAR_PROVIDES` (comma separated) lists `capability`, or is unset (everything is provided).
    static func provides(_ capability: String) -> Bool {
        guard let value = ProcessInfo.processInfo.environment["CLEAR_PROVIDES"] else { return true }
        return value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.contains(capability)
    }
}
