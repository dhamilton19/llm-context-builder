import Foundation

struct TreeFilterResult {
    let nodes: [FileNode]
    let pathsToExpand: Set<String>
}

/// Live search + extension filtering over the loaded tree. Unlike the
/// original app, gitignore exclusion isn't re-applied here: with a single
/// native process (no separate main/renderer split) `FileSystemService`
/// already excludes ignored paths once, at load time.
enum TreeFilter {
    static func filter(_ nodes: [FileNode], query: String, selectedExtensions: Set<String>) -> TreeFilterResult {
        var pathsToExpand: Set<String> = []
        let filtered = filterRecursive(nodes, query: query, selectedExtensions: selectedExtensions, pathsToExpand: &pathsToExpand)
        return TreeFilterResult(nodes: filtered, pathsToExpand: pathsToExpand)
    }

    static func allFilePaths(_ nodes: [FileNode]) -> [String] {
        var result: [String] = []
        collectFilePaths(nodes, into: &result)
        return result
    }

    static func allPaths(_ nodes: [FileNode]) -> [String] {
        var result: [String] = []
        for node in nodes {
            result.append(node.path)
            if let children = node.children { result.append(contentsOf: allPaths(children)) }
        }
        return result
    }

    static func allDirectoryPaths(_ nodes: [FileNode]) -> [String] {
        var result: [String] = []
        for node in nodes where node.isDirectory {
            result.append(node.path)
            if let children = node.children { result.append(contentsOf: allDirectoryPaths(children)) }
        }
        return result
    }

    // MARK: - Private

    private static func collectFilePaths(_ nodes: [FileNode], into result: inout [String]) {
        for node in nodes {
            if node.isDirectory {
                if let children = node.children { collectFilePaths(children, into: &result) }
            } else {
                result.append(node.path)
            }
        }
    }

    private static func filterRecursive(
        _ nodes: [FileNode], query: String, selectedExtensions: Set<String>, pathsToExpand: inout Set<String>
    ) -> [FileNode] {
        let lowerQuery = query.lowercased()
        var result: [FileNode] = []

        for node in nodes {
            let nameMatches = query.isEmpty || node.name.lowercased().contains(lowerQuery)

            if node.isDirectory {
                let filteredChildren = filterRecursive(
                    node.children ?? [], query: query, selectedExtensions: selectedExtensions, pathsToExpand: &pathsToExpand)
                if !filteredChildren.isEmpty || nameMatches {
                    if !filteredChildren.isEmpty && !query.isEmpty {
                        pathsToExpand.insert(node.path)
                    }
                    result.append(FileNode(name: node.name, path: node.path, kind: .directory, size: node.size, children: filteredChildren))
                }
            } else {
                let extMatches = FileTypeAnalyzer.shouldInclude(node.name, selectedExtensions: selectedExtensions)
                if nameMatches && extMatches {
                    result.append(node)
                }
            }
        }

        return result
    }
}
