import Foundation

enum FileNodeKind: String {
    case file
    case directory
}

/// A node in the project's directory tree. `path` is always the forward-slash
/// relative path from the loaded root (never absolute, never backslash).
final class FileNode: Identifiable {
    let id: String
    let name: String
    let path: String
    let kind: FileNodeKind
    let size: Int64?
    var children: [FileNode]?

    init(name: String, path: String, kind: FileNodeKind, size: Int64? = nil, children: [FileNode]? = nil) {
        self.id = path
        self.name = name
        self.path = path
        self.kind = kind
        self.size = size
        self.children = children
    }

    var isDirectory: Bool { kind == .directory }
}
