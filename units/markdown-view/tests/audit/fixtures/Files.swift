import Foundation

/// Small synthetic PNG files (3x2 red, 5x4 blue), written from base64.
nonisolated enum PNGFixtures {
    static let a = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAIAAAASFvFNAAAAEElEQVR4nGM4IScHQQxwFgBBAAYZPEVBlgAAAABJRU5ErkJggg==")!
    static let b = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAUAAAAECAIAAADJUWIXAAAAEUlEQVR4nGMQ0biDjBhI5AMArL4V4XtpmkQAAAAASUVORK5CYII=")!
}

/// A real temporary folder, removed by `remove()`.
nonisolated final class TempFolder {
    let url: URL

    init() {
        url = FileManager.default.temporaryDirectory.appendingPathComponent("cvaudit-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    /// Creates (and returns) a subfolder or the folder of a file path.
    @discardableResult
    func folder(_ path: String) -> URL {
        let u = url.appendingPathComponent(path, isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    @discardableResult
    func write(_ data: Data, to path: String) -> URL {
        let u = url.appendingPathComponent(path)
        try? FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: u)
        return u
    }

    func link(_ path: String, to target: URL) {
        let u = url.appendingPathComponent(path)
        try? FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? FileManager.default.createSymbolicLink(at: u, withDestinationURL: target)
    }

    func remove() { try? FileManager.default.removeItem(at: url) }
}
