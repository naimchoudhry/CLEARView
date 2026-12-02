// clear-implements: viewer-window#7.1
// clear-implements: viewer-window#7.2
// clear-implements: viewer-window#7.4
import MarkdownView
import MarkdownViewContract
import SwiftUI
import ViewerWindow
import ViewerWindowContract

/// The composition root: one window showing the viewer model, with the Markdown view in its detail pane.
@main
struct CLEARViewApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: CLEARViewAppDelegate

    var body: some Scene {
        Window("CLEARView", id: "viewer") {
            ViewerWindowUnit.makeWindowView(model: appDelegate.model) { document, root, onOpenLocalFile in
                MarkdownViewUnit.makeView(document: document,
                                          configuration: MarkdownViewConfiguration(root: root, onOpenLocalFile: onOpenLocalFile))
            }
            .frame(minWidth: 640, minHeight: 400)
        }
        .defaultSize(width: 1100, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open…") {
                    appDelegate.model.showOpenPanel()
                }
                .keyboardShortcut("o")
            }
        }
    }
}
