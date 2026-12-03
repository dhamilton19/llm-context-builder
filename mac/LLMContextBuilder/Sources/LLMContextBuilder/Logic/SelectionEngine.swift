import Foundation

enum SelectionState {
    case none
    case partial
    case full
}

/// Cascading checkbox-tree selection: selecting a node selects all its
/// descendants and auto-selects any ancestor whose whole subtree becomes
/// selected; deselecting a node clears its descendants and unconditionally
/// clears all ancestors (they can no longer be "fully selected"). The
/// project root is addressed by `rootPath` (the absolute path), the only
/// non-relative key ever stored in `selections`.
enum SelectionEngine {
    static func toggleSelect(path: String, rootPath: String, tree: [FileNode], selections: Set<String>) -> Set<String> {
        var selections = selections
        let isRoot = path == rootPath
        // Decide from what the checkbox displays, not from whether the node's
        // own path is in the set; the two can disagree (e.g. all children
        // selected but the folder entry missing), which made clicks no-ops.
        let displayed: SelectionState
        if isRoot {
            displayed = rootSelectionState(rootPath: rootPath, tree: tree, selections: selections)
        } else if let node = findNode(path: path, in: tree) {
            displayed = selectionState(for: node, selections: selections)
        } else {
            displayed = selections.contains(path) ? .full : .none
        }
        let willSelect = displayed != .full

        if willSelect {
            selections.insert(path)
            if isRoot {
                for node in tree { insertSubtree(node, into: &selections) }
            } else if let node = findNode(path: path, in: tree) {
                insertSubtree(node, into: &selections)
            }
            if !isRoot {
                for ancestorPath in ancestorPaths(of: path).reversed() {
                    if let ancestorNode = findNode(path: ancestorPath, in: tree),
                        areAllChildrenSelected(ancestorNode, selections: selections)
                    {
                        selections.insert(ancestorPath)
                    }
                }
                if areAllChildrenSelected(tree, selections: selections) {
                    selections.insert(rootPath)
                }
            }
        } else {
            selections.remove(path)
            if isRoot {
                selections.removeAll()
            } else {
                if let node = findNode(path: path, in: tree) {
                    removeSubtree(node, into: &selections)
                }
                for ancestorPath in ancestorPaths(of: path) {
                    selections.remove(ancestorPath)
                }
                selections.remove(rootPath)
            }
        }
        return selections
    }

    static func toggleAll(rootPath: String, tree: [FileNode], selections: Set<String>) -> Set<String> {
        if !selections.isEmpty { return [] }
        var result: Set<String> = [rootPath]
        for node in tree { insertSubtree(node, into: &result) }
        return result
    }

    static func selectionState(for node: FileNode, selections: Set<String>) -> SelectionState {
        if selections.contains(node.path) { return .full }
        guard node.isDirectory, let children = node.children, !children.isEmpty else { return .none }
        var anySelected = false
        var allSelected = true
        for child in children {
            let state = selectionState(for: child, selections: selections)
            if state != .none { anySelected = true }
            if state != .full { allSelected = false }
        }
        if allSelected { return .full }
        return anySelected ? .partial : .none
    }

    static func rootSelectionState(rootPath: String, tree: [FileNode], selections: Set<String>) -> SelectionState {
        if selections.contains(rootPath) { return .full }
        if tree.isEmpty { return .none }
        var anySelected = false
        var allSelected = true
        for node in tree {
            let state = selectionState(for: node, selections: selections)
            if state != .none { anySelected = true }
            if state != .full { allSelected = false }
        }
        if allSelected { return .full }
        return anySelected ? .partial : .none
    }

    static func selectedFileCount(selections: Set<String>, tree: [FileNode]) -> Int {
        var index: [String: FileNode] = [:]
        indexNodes(tree, into: &index)
        return selections.reduce(0) { count, path in
            count + ((index[path]?.isDirectory == false) ? 1 : 0)
        }
    }

    // MARK: - Helpers

    private static func indexNodes(_ nodes: [FileNode], into index: inout [String: FileNode]) {
        for node in nodes {
            index[node.path] = node
            if let children = node.children { indexNodes(children, into: &index) }
        }
    }

    private static func findNode(path: String, in nodes: [FileNode]) -> FileNode? {
        for node in nodes {
            if node.path == path { return node }
            if let children = node.children, let found = findNode(path: path, in: children) {
                return found
            }
        }
        return nil
    }

    private static func insertSubtree(_ node: FileNode, into selections: inout Set<String>) {
        selections.insert(node.path)
        node.children?.forEach { insertSubtree($0, into: &selections) }
    }

    private static func removeSubtree(_ node: FileNode, into selections: inout Set<String>) {
        selections.remove(node.path)
        node.children?.forEach { removeSubtree($0, into: &selections) }
    }

    private static func areAllChildrenSelected(_ node: FileNode, selections: Set<String>) -> Bool {
        guard let children = node.children else { return true }
        return areAllChildrenSelected(children, selections: selections)
    }

    private static func areAllChildrenSelected(_ nodes: [FileNode], selections: Set<String>) -> Bool {
        guard !nodes.isEmpty else { return true }
        for node in nodes {
            if node.isDirectory {
                if !selections.contains(node.path) || !areAllChildrenSelected(node, selections: selections) {
                    return false
                }
            } else if !selections.contains(node.path) {
                return false
            }
        }
        return true
    }

    private static func ancestorPaths(of path: String) -> [String] {
        var segments = path.split(separator: "/").map(String.init)
        guard !segments.isEmpty else { return [] }
        segments.removeLast()
        var result: [String] = []
        var prefix = ""
        for segment in segments {
            prefix = prefix.isEmpty ? segment : "\(prefix)/\(segment)"
            result.append(prefix)
        }
        return result
    }
}
