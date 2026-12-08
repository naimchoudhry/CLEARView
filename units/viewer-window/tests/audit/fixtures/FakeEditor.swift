import Foundation
import ViewerWindowContract

/// An editor under the test's control: says whether Markdown Studio is installed, records each `edit(_:)` request (the list of URLs it was given), and
/// can be told to fail with an error whose `localizedDescription` the test chose.
final class FakeEditor: ViewerFileEditing {
    var isAvailable: Bool
    /// One entry per `edit(_:)` call, holding the URLs of that request in the order given.
    private(set) var requests: [[URL]] = []
    private var failure: NSError?

    init(isAvailable: Bool = true) {
        self.isAvailable = isAvailable
    }

    /// From now on `edit(_:)` throws an error with this `localizedDescription`.
    func failEdits(with message: String) {
        failure = NSError(domain: "FakeEditor", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    func edit(_ urls: [URL]) async throws {
        requests.append(urls)
        if let failure { throw failure }
    }
}
