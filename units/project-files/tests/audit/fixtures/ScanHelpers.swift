import Foundation
import Testing
import ProjectFilesContract
import ProjectFiles

extension Result {
    var success: Success? { if case .success(let value) = self { return value } else { return nil } }
    var failure: Failure? { if case .failure(let error) = self { return error } else { return nil } }
}

func scanResult(_ url: URL) async -> Result<ProjectTree, ProjectFilesError> {
    let scanner = ProjectFilesUnit.makeScanner()
    do throws(ProjectFilesError) {
        return .success(try await scanner.scan(url))
    } catch {
        return .failure(error)
    }
}

func readResult(_ url: URL) async -> Result<String, ProjectFilesError> {
    let reader = ProjectFilesUnit.makeReader()
    do throws(ProjectFilesError) {
        return .success(try await reader.read(url))
    } catch {
        return .failure(error)
    }
}

/// Scans and requires success; records the clause on failure.
func scanOK(_ url: URL, clause: String, sourceLocation: SourceLocation = #_sourceLocation) async throws -> ProjectTree {
    let result = await scanResult(url)
    return try #require(result.success, "clause \(clause): expected a tree, got \(result)", sourceLocation: sourceLocation)
}

/// Relative paths of the tree's items, depth first: a folder, then what it holds.
func flatten(_ items: [ProjectItem]) -> [String] {
    var out: [String] = []
    for item in items {
        switch item {
        case .file(let file): out.append(file.relativePath)
        case .folder(let folder):
            out.append(folder.relativePath)
            out += flatten(folder.items)
        }
    }
    return out
}

func toExpected(_ items: [ProjectItem]) -> [Expected] {
    items.map { item in
        switch item {
        case .file(let f): .file(name: f.name, path: f.relativePath)
        case .folder(let d): .folder(name: d.name, path: d.relativePath, items: toExpected(d.items))
        }
    }
}

/// Problems with names, relative paths and URLs (2.13 "inside the folders that lead to it", 2.7).
func structureProblems(_ tree: ProjectTree) -> [String] {
    var out: [String] = []
    func walk(_ items: [ProjectItem], parent: String) {
        for item in items {
            switch item {
            case .file(let f):
                let rel = parent.isEmpty ? f.name : parent + "/" + f.name
                if f.relativePath != rel { out.append("file \(f.name): path \(f.relativePath), expected \(rel)") }
                let expectedPath = tree.root.path + "/" + rel
                if f.url.path != expectedPath { out.append("file \(rel): url path \(f.url.path), expected \(expectedPath)") }
                if f.url.lastPathComponent != f.name { out.append("file \(rel): url name \(f.url.lastPathComponent)") }
                if !f.url.isFileURL { out.append("file \(rel): url is not a file URL") }
            case .folder(let d):
                let rel = parent.isEmpty ? d.name : parent + "/" + d.name
                if d.relativePath != rel { out.append("folder \(d.name): path \(d.relativePath), expected \(rel)") }
                walk(d.items, parent: d.relativePath)
            }
        }
    }
    walk(tree.items, parent: "")
    return out
}

func firstFilePath(_ items: [ProjectItem]) -> String? {
    for item in items {
        switch item {
        case .file(let f): return f.relativePath
        case .folder: break
        }
    }
    for item in items {
        if case .folder(let d) = item, let found = firstFilePath(d.items) { return found }
    }
    return nil
}

/// The Finder order the spec names, used by the oracles.
func finderLess(_ a: String, _ b: String) -> Bool { a.localizedStandardCompare(b) == .orderedAscending }
