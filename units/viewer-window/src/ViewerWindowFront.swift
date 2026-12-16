// clear-implements: viewer-window#9.11
import AppKit
import SwiftUI

/// Runs `cameToFront` when the window it is in becomes the main window. With a sheet on the window, macOS makes the
/// sheet the key window, and SwiftUI's `appearsActive` stays false under it, but the window still becomes the main one.
struct ViewerWindowFront: NSViewRepresentable {
    let cameToFront: () -> Void

    func makeNSView(context: Context) -> WindowFollowingView {
        WindowFollowingView()
    }

    func updateNSView(_ view: WindowFollowingView, context: Context) {
        view.cameToFront = cameToFront
    }

    final class WindowFollowingView: NSView {
        var cameToFront: () -> Void = {}

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            let center = NotificationCenter.default
            center.removeObserver(self, name: NSWindow.didBecomeMainNotification, object: nil)
            if let newWindow {
                center.addObserver(self, selector: #selector(windowDidBecomeMain),
                                   name: NSWindow.didBecomeMainNotification, object: newWindow)
            }
        }

        @objc private func windowDidBecomeMain(_ notification: Notification) {
            cameToFront()
        }
    }
}
