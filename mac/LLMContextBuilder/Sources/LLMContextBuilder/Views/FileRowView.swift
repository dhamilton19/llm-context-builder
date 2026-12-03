import SwiftUI

struct FileRowView: View {
    @Bindable var state: AppState
    let node: FileNode
    let depth: Int

    private var isExpanded: Bool { state.expandedDirs.contains(node.path) }
    private var selectionState: SelectionState { SelectionEngine.selectionState(for: node, selections: state.selections) }
    private var isMatch: Bool {
        !state.searchQuery.isEmpty && node.name.localizedCaseInsensitiveContains(state.searchQuery)
    }

    @State private var hovering = false
    private var isDotFolder: Bool { node.isDirectory && node.name.hasPrefix(".") }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                if node.isDirectory {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .frame(width: 12)
                        .foregroundStyle(.secondary)
                        .contentShape(Rectangle())
                        .onTapGesture { state.toggleExpanded(node.path) }
                } else {
                    Spacer().frame(width: 12)
                }

                TriStateCheckbox(state: selectionState) { state.toggleSelect(node.path) }

                Image(systemName: iconName)
                    .foregroundStyle(iconColor)
                    .frame(width: 16)

                Text(node.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(isDotFolder ? Color.secondary : Color.primary)
                    .background(isMatch ? Color.yellow.opacity(0.35) : .clear)

                Spacer()

                if let size = node.size {
                    Text(formattedSize(size))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.leading, CGFloat(depth) * 16 + 6)
            .padding(.trailing, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.primary.opacity(hovering ? 0.06 : 0))
                    .padding(.horizontal, 2)
            )
            .contentShape(Rectangle())
            .onHover { hovering = $0 }

            if node.isDirectory, isExpanded, let children = node.children {
                ForEach(children) { child in
                    FileRowView(state: state, node: child, depth: depth + 1)
                }
            }
        }
    }

    private var iconName: String {
        guard !node.isDirectory else { return isExpanded ? "folder" : "folder.fill" }
        let ext = FileTypeAnalyzer.fileExtension(of: node.name)
        switch ext {
        case "png", "jpg", "jpeg", "gif", "svg", "webp": return "photo"
        case "mp4", "mov", "avi", "mkv": return "film"
        case "zip", "tar", "gz", "rar", "7z": return "archivebox"
        case "swift", "ts", "tsx", "js", "jsx", "py", "go", "rs", "java", "c", "cpp", "rb": return "chevron.left.forwardslash.chevron.right"
        default: return "doc.text"
        }
    }

    private var iconColor: Color {
        node.isDirectory ? Color.accentColor.opacity(isDotFolder ? 0.5 : 0.85) : Color.secondary.opacity(0.8)
    }

    private func formattedSize(_ bytes: Int64) -> String {
        let units = ["B", "KB", "MB", "GB"]
        var value = Double(bytes)
        var unitIndex = 0
        while value >= 1024, unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }
        return unitIndex == 0 ? "\(Int(value)) \(units[unitIndex])" : String(format: "%.1f %@", value, units[unitIndex])
    }
}

struct TriStateCheckbox: View {
    let state: SelectionState
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(state == .none ? Color.clear : Color.accentColor)
                    .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.secondary.opacity(0.5)))
                    .frame(width: 15, height: 15)
                switch state {
                case .full:
                    Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                case .partial:
                    Rectangle().fill(.white).frame(width: 7, height: 2)
                case .none:
                    EmptyView()
                }
            }
            // Plain buttons only hit-test visible pixels; an unchecked box is
            // transparent, so give it a solid (slightly larger) hit area.
            .frame(width: 22, height: 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
