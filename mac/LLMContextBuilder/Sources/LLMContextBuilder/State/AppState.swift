import Foundation
import Observation

@Observable
final class AppState {
    var dirPath: String = ""
    var tree: [FileNode] = []
    var selections: Set<String> = []
    var expandedDirs: Set<String> = []
    var searchQuery: String = "" {
        didSet {
            guard searchQuery != oldValue else { return }
            let result = TreeFilter.filter(tree, query: searchQuery, selectedExtensions: selectedFileTypes)
            expandedDirs.formUnion(result.pathsToExpand)
        }
    }
    var selectedFileTypes: Set<String> = []
    var outputFormat: OutputFormat = .xml {
        didSet {
            guard outputFormat != oldValue else { return }
            regeneratePreview()
        }
    }

    var loading = false
    var loadingPreview = false
    var copySuccess = false
    var error: String? = nil
    var previewContent: String = ""
    var recentPaths: [RecentPath] = RecentPathsStore.shared.load()

    var filteredTree: [FileNode] {
        TreeFilter.filter(tree, query: searchQuery, selectedExtensions: selectedFileTypes).nodes
    }

    var selectedFileCount: Int {
        SelectionEngine.selectedFileCount(selections: selections, tree: tree)
    }

    var allAvailableFiles: [String] {
        TreeFilter.allFilePaths(TreeFilter.filter(tree, query: "", selectedExtensions: []).nodes)
    }

    var previewLineCount: Int {
        previewContent.isEmpty ? 0 : previewContent.components(separatedBy: "\n").count
    }

    var previewTokenEstimate: Int {
        Int((Double(previewContent.count) / 4.0).rounded(.up))
    }

    var hasDirectoryLoaded: Bool { !dirPath.isEmpty }

    // MARK: - Directory lifecycle

    func browseDirectory() {
        guard let path = FolderPicker.pickDirectory() else { return }
        openDirectory(path)
    }

    func openDirectory(_ path: String) {
        loading = true
        error = nil
        do {
            tree = try loadTree(path: path)
            dirPath = path
            selections = []
            expandedDirs = [path]
            searchQuery = ""
            selectedFileTypes = []
            recentPaths = RecentPathsStore.shared.add(path: path)
            regeneratePreview()
        } catch {
            self.error = error.localizedDescription
            scheduleErrorClear()
        }
        loading = false
    }

    func refresh() {
        guard hasDirectoryLoaded else { return }
        do {
            tree = try loadTree(path: dirPath)
            regeneratePreview()
        } catch {
            self.error = error.localizedDescription
            scheduleErrorClear()
        }
    }

    func clearDirectory() {
        dirPath = ""
        tree = []
        selections = []
        expandedDirs = []
        searchQuery = ""
        selectedFileTypes = []
        previewContent = ""
        error = nil
    }

    func removeRecentPath(_ path: String) {
        recentPaths = RecentPathsStore.shared.remove(path: path)
    }

    private func loadTree(path: String) throws -> [FileNode] {
        TreeSort.sortRecursively(try FileSystemService.loadTree(rootURL: URL(fileURLWithPath: path)))
    }

    // MARK: - Selection

    func toggleSelect(_ path: String) {
        selections = SelectionEngine.toggleSelect(path: path, rootPath: dirPath, tree: filteredTree, selections: selections)
        regeneratePreview()
    }

    func toggleAll() {
        selections = SelectionEngine.toggleAll(rootPath: dirPath, tree: filteredTree, selections: selections)
        regeneratePreview()
    }

    func toggleExpanded(_ path: String) {
        if expandedDirs.contains(path) {
            expandedDirs.remove(path)
        } else {
            expandedDirs.insert(path)
        }
    }

    func expandAll() {
        var dirs = Set(TreeFilter.allDirectoryPaths(filteredTree))
        dirs.insert(dirPath)
        expandedDirs = dirs
    }

    func collapseAll() {
        expandedDirs = []
    }

    // MARK: - Preview / clipboard

    func regeneratePreview() {
        guard !selections.isEmpty, hasDirectoryLoaded else {
            previewContent = ""
            loadingPreview = false
            return
        }
        loadingPreview = true
        let root = dirPath
        let sels = Array(selections)
        let format = outputFormat
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let content = ContextGenerator.generate(rootPath: root, selections: sels, format: format)
            DispatchQueue.main.async {
                guard let self, self.dirPath == root, self.outputFormat == format else { return }
                self.previewContent = content
                self.loadingPreview = false
            }
        }
    }

    func copyToClipboard() {
        guard !selections.isEmpty else { return }
        let content = ContextGenerator.generate(rootPath: dirPath, selections: Array(selections), format: outputFormat)
        ClipboardService.copy(content)
        copySuccess = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            self?.copySuccess = false
        }
    }

    private func scheduleErrorClear() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.error = nil
        }
    }
}
