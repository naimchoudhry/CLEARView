import AppKit
import Foundation
import SwiftUI

/// Hosts a SwiftUI view offscreen and records the Markdown the guide or version history passes to `render`.
@MainActor
final class RenderRecorder {
    private(set) var markdowns: [String] = []

    var render: (String) -> AnyView {
        { [self] markdown in
            markdowns.append(markdown)
            return AnyView(Text(markdown))
        }
    }

    /// Lays the view out in an unshown window and polls (up to 5 s) until `done` holds for some rendered Markdown.
    func host(_ view: AnyView, until done: (String) -> Bool) async -> Bool {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 960, height: 700), styleMask: [.titled, .resizable], backing: .buffered, defer: true)
        let hosting = NSHostingView(rootView: view)
        hosting.frame = NSRect(x: 0, y: 0, width: 960, height: 700)
        window.contentView = hosting
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            hosting.layoutSubtreeIfNeeded()
            if markdowns.contains(where: done) { return true }
            try? await Task.sleep(nanoseconds: 50_000_000)
        }
        return markdowns.contains(where: done)
    }
}
