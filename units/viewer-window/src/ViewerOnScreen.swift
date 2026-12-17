// clear-implements: viewer-window#12.16
import AppKit
import SwiftUI

/// Keeps `isOnScreen` true while the view it is behind is in a window and not hidden, as a hidden sidebar's content is.
struct ViewerOnScreen: NSViewRepresentable {
    @Binding var isOnScreen: Bool

    func makeNSView(context: Context) -> HidingView {
        // Set before the view first enters a window, so that its first report isn't missed.
        let view = HidingView()
        view.onScreenChanged = report
        return view
    }

    func updateNSView(_ view: HidingView, context: Context) {
        view.onScreenChanged = report
    }

    private func report(_ value: Bool) {
        if isOnScreen != value { isOnScreen = value }
    }

    final class HidingView: NSView {
        var onScreenChanged: (Bool) -> Void = { _ in }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            tell()
        }

        override func viewDidHide() {
            super.viewDidHide()
            tell()
        }

        override func viewDidUnhide() {
            super.viewDidUnhide()
            tell()
        }

        private func tell() {
            onScreenChanged(window != nil && !isHiddenOrHasHiddenAncestor)
        }
    }
}
