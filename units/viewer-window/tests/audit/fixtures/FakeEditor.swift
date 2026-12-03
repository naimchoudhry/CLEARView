import Foundation
import ViewerWindowContract

/// An editor under the test's control: says whether Markdown Studio is installed, records each `edit(_:)` URL, and
/// can be told to fail with an error whose `localizedDescription` the test chose.
final class FakeEditor: ViewerFileEditing {
    var isAvailable: Bool
    private(set) var edited: [URL] = []
    private var failure: NSError?

    init(isAvailable: Bool = true) {
        self.isAvailable = isAvailable
    }

    /// From now on `edit(_:)` throws an error with this `localizedDescription`.
    func failEdits(with message: String) {
        failure = NSError(domain: "FakeEditor", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    func edit(_ url: URL) async throws {
        edited.append(url)
        if let failure { throw failure }
    }
}
