import Foundation

/// Directories sort before files; within the same kind, names sort
/// alphabetically with numeric-aware comparison (matches the JS tree's
/// `localeCompare(..., { numeric: true })`).
enum TreeSort {
    static func sorted(_ nodes: [FileNode]) -> [FileNode] {
        nodes.sorted { a, b in
            if a.isDirectory != b.isDirectory { return a.isDirectory }
            return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    static func sortRecursively(_ nodes: [FileNode]) -> [FileNode] {
        let ordered = sorted(nodes)
        for node in ordered where node.isDirectory {
            if let children = node.children {
                node.children = sortRecursively(children)
            }
        }
        return ordered
    }
}
