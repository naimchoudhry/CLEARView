// clear-implements: viewer-window#9.1
// clear-implements: viewer-window#9.2
// clear-implements: viewer-window#9.3
// clear-implements: viewer-window#9.4
// clear-implements: viewer-window#9.6
// clear-implements: viewer-window#9.8
// clear-implements: viewer-window#10.14
// clear-implements: viewer-window#18.4
import EvidenceContract
import Foundation
import Observation
import ViewerWindowContract

/// The app's viewer windows: one model per window, the window most recently in front, and the models made for items
/// Finder handed the app, each waiting for a window of its own.
@Observable
final class ViewerWindows: ViewerWindowsModeling {
    private(set) var models: [any ViewerModeling] = []
    /// The models of the windows that have come to the front, the most recent last.
    private var frontOrder: [ObjectIdentifier] = []
    /// Windows to open for models waiting for one, less those already on their way. A window's view opens them
    /// (`takeWindowRequest`).
    private(set) var windowRequests = 0
    /// The model of the viewer window that is the key window, while one is.
    private var keyModelID: ObjectIdentifier?
    /// Models made for items Finder handed the app, waiting for a window, oldest first.
    @ObservationIgnored private var waiting: [any ViewerModeling] = []
    /// Windows opened for waiting models (`takeWindowRequest`) that haven't asked for a model yet.
    @ObservationIgnored private var windowsOnTheirWay = 0
    @ObservationIgnored private var hasFinishedLaunching = false
    /// Set once a window has asked for its model. Until then, the first model waiting is the launch window's.
    @ObservationIgnored private var aWindowHasAskedForAModel = false
    @ObservationIgnored private let makeModel: () -> any ViewerModeling

    init(makeModel: @escaping () -> any ViewerModeling) {
        self.makeModel = makeModel
    }

    var frontModel: (any ViewerModeling)? {
        guard let id = frontOrder.last else { return nil }
        return models.first { ObjectIdentifier($0) == id }
    }

    /// The key window's model, while a viewer window is the key window.
    var keyModel: (any ViewerModeling)? {
        guard let keyModelID else { return nil }
        return models.first { ObjectIdentifier($0) == keyModelID }
    }

    func modelForNewWindow() -> any ViewerModeling {
        aWindowHasAskedForAModel = true
        let model: any ViewerModeling
        if waiting.isEmpty {
            model = makeModel()
            models.append(model)
            // File ▸ New Window: the open panel at once. The launch window's model waits for the launch to finish.
            if hasFinishedLaunching { model.showOpenPanel() }
        } else {
            // A window opened for it, or one that came anyway, such as the app's when no viewer window was open.
            model = waiting.removeFirst()
            windowsOnTheirWay = max(windowsOnTheirWay - 1, 0)
        }
        updateWindowRequests()
        activate(model)
        return model
    }

    @discardableResult func open(_ urls: [URL]) -> Task<Void, Never> {
        guard !urls.isEmpty else { return Task {} }
        var remaining = urls[...]
        var opening: [Task<Void, Never>] = []
        // The first item goes to the window in front while it shows nothing, or an open that failed.
        if let front = frontModel, Self.showsNothingOpen(front.state) {
            opening.append(front.open([remaining.removeFirst()]))
        }
        for url in remaining {
            let model = makeModel()
            models.append(model)
            waiting.append(model)
            opening.append(model.open([url]))
        }
        updateWindowRequests()
        return Task {
            for task in opening {
                await task.value
            }
        }
    }

    func appDidFinishLaunching() {
        guard !hasFinishedLaunching else { return }
        hasFinishedLaunching = true
        for model in models where !waiting.contains(where: { $0 === model }) {
            model.appDidFinishLaunching()
        }
        updateWindowRequests()
    }

    func activate(_ model: any ViewerModeling) {
        let id = ObjectIdentifier(model)
        guard models.contains(where: { $0 === model }), frontOrder.last != id else { return }
        frontOrder.removeAll { $0 == id }
        frontOrder.append(id)
    }

    func close(_ model: any ViewerModeling) {
        let id = ObjectIdentifier(model)
        model.windowDidClose()
        models.removeAll { $0 === model }
        waiting.removeAll { $0 === model }
        frontOrder.removeAll { $0 == id }
        if keyModelID == id { keyModelID = nil }
        updateWindowRequests()
    }

    /// A worktree chosen in a menu: a model for a new window, opening its folder, which waits for its window as an
    /// item from Finder does (9.3). The one the window shows, or a missing one, opens nothing (18.4).
    @discardableResult func openWorktree(_ worktree: EvidenceWorktree) -> Task<Void, Never> {
        guard !worktree.isAskedAbout, !worktree.isMissing else { return Task {} }
        let model = makeModel()
        models.append(model)
        waiting.append(model)
        let opening = model.open([worktree.folder])
        updateWindowRequests()
        return opening
    }

    /// Move Tab to New Window: a model for a new window, opening what the tab shows, which waits for its window as an
    /// item from Finder does (9.3); the tab's own window then closes the tab.
    @discardableResult func moveTabToNewWindow(_ id: ViewerTab.ID, of model: any ViewerModeling) -> Task<Void, Never> {
        guard models.contains(where: { $0 === model }), let movedTab = model.movedTab(id) else { return Task {} }
        let newModel = makeModel()
        models.append(newModel)
        waiting.append(newModel)
        let opening = newModel.open(movedTab)
        let closing = model.closeTab(id)
        updateWindowRequests()
        return Task {
            await opening.value
            await closing.value
        }
    }

    /// Takes a window request, if there is one, for the caller to open a window for.
    func takeWindowRequest() -> Bool {
        guard windowRequests > 0 else { return false }
        windowsOnTheirWay += 1
        updateWindowRequests()
        return true
    }

    /// Once the app has finished launching, asks for a window for each waiting model with none on its way. The
    /// window opened at launch takes the first waiting model, if it hasn't asked for one yet.
    private func updateWindowRequests() {
        guard hasFinishedLaunching else { return }
        let forLaunchWindow = aWindowHasAskedForAModel ? 0 : 1
        let requests = max(waiting.count - windowsOnTheirWay - forLaunchWindow, 0)
        if windowRequests != requests { windowRequests = requests }
    }

    /// The window showing `model` became the key window, or stopped being it.
    func windowOf(_ model: any ViewerModeling, isKey: Bool) {
        let id = ObjectIdentifier(model)
        if isKey {
            keyModelID = id
        } else if keyModelID == id {
            keyModelID = nil
        }
    }

    private static func showsNothingOpen(_ state: ViewerState) -> Bool {
        switch state {
        case .nothingOpen, .failed: true
        case .loading, .open: false
        }
    }
}
