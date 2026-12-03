import SwiftUI

struct FileTreeView: View {
    @Bindable var state: AppState

    private var rootName: String { (state.dirPath as NSString).lastPathComponent }
    private var rootExpanded: Bool { state.expandedDirs.contains(state.dirPath) }
    private var rootSelectionState: SelectionState {
        SelectionEngine.rootSelectionState(rootPath: state.dirPath, tree: state.filteredTree, selections: state.selections)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                rootRow
                if rootExpanded {
                    ForEach(state.filteredTree) { child in
                        FileRowView(state: state, node: child, depth: 1)
                    }
                }
                if state.filteredTree.isEmpty {
                    emptyState
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var rootRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .rotationEffect(.degrees(rootExpanded ? 90 : 0))
                .frame(width: 12)
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
                .onTapGesture { state.toggleExpanded(state.dirPath) }

            TriStateCheckbox(state: rootSelectionState) { state.toggleSelect(state.dirPath) }

            Image(systemName: rootExpanded ? "folder" : "folder.fill")
                .foregroundStyle(Color.accentColor)

            Text(rootName).fontWeight(.medium).lineLimit(1)

            Spacer()

            Button {
                state.clearDirectory()
            } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Text(state.searchQuery.isEmpty ? "📁" : "🔍").font(.title)
            Text(state.searchQuery.isEmpty ? "No files found" : "No matches found")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    }
}
