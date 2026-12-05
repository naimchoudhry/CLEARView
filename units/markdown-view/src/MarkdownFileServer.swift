// clear-implements: markdown-view#5.1
// clear-implements: web-content-safety#3.1
// clear-implements: web-content-safety#3.2
import Foundation
import MarkdownViewContract
import UniformTypeIdentifiers

/// Answers the page's `clearview://project/<path>` requests with regular files inside the opened folder only.
nonisolated enum MarkdownFileServer {
    static func response(for url: URL, root: URL?) -> MarkdownFileResponse {
        guard let root, url.scheme?.lowercased() == MarkdownPageNames.scheme, url.host() == MarkdownPageNames.host
        else { return .notFound }
        let relativePath = url.path(percentEncoded: false).drop(while: { $0 == "/" })
        // Real paths, so neither `..` nor a symbolic link inside the folder can lead outside it.
        guard !relativePath.isEmpty,
              let realRoot = realPath(root.path(percentEncoded: false)),
              let realFile = realPath(root.appending(path: String(relativePath)).path(percentEncoded: false)),
              realFile.hasPrefix(realRoot.hasSuffix("/") ? realRoot : realRoot + "/")
        else { return .notFound }
        let file = URL(filePath: realFile)
        guard (try? file.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true,
              let data = try? Data(contentsOf: file)
        else { return .notFound }
        return .file(data: data, mimeType: mimeType(forExtension: file.pathExtension))
    }

    /// The MIME type macOS gives the extension, in any letter case, or "application/octet-stream".
    static func mimeType(forExtension ext: String) -> String {
        guard !ext.isEmpty, let mimeType = UTType(filenameExtension: ext.lowercased())?.preferredMIMEType else {
            return "application/octet-stream"
        }
        return mimeType
    }

    private static func realPath(_ path: String) -> String? {
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
    }
}
