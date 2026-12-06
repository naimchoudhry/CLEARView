import AppKit

/// The windows the evidence makes itself, so a test can tell them from a window the page opened. Tests run at the
/// same time and open and close their own windows, so a count of the app's windows doesn't say what one test did.
@MainActor enum AuditWindows {
    private static let made = NSHashTable<NSWindow>.weakObjects()

    /// A window for the evidence, not released when closed, and known as the evidence's own.
    static func make(_ frame: CGRect) -> NSWindow {
        let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        made.add(window)
        return window
    }

    static func isEvidence(_ window: NSWindow) -> Bool { made.contains(window) }
}

/// The app's windows when it was made. `appeared` lists the windows that exist now and didn't then, other than the
/// evidence's own (web-content-safety#2.2).
@MainActor final class WindowWatch {
    private let before: [NSWindow]

    init() { before = NSApplication.shared.windows }

    var appeared: [NSWindow] {
        NSApplication.shared.windows.filter { window in
            !AuditWindows.isEvidence(window) && !before.contains { $0 === window }
        }
    }

    /// The new windows, described for a failure message.
    var description: String {
        let list = appeared.map { "\(type(of: $0)) \"\($0.title)\" \(NSStringFromRect($0.frame))" }
        return list.isEmpty ? "none" : list.joined(separator: ", ")
    }
}
