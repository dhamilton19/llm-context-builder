import SwiftUI

struct FilterSheetView: View {
    @Bindable var state: AppState
    @Environment(\.dismiss) private var dismiss

    private var counts: [FileTypeCount] { FileTypeAnalyzer.analyze(files: state.allAvailableFiles) }
    private var selectedCount: Int { state.selectedFileTypes.count }
    private var totalCount: Int { counts.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Filter by File Type").font(.headline)
                Spacer()
                Button("Done") { dismiss() }
            }

            HStack {
                Button("Select All") {
                    state.selectedFileTypes = Set(counts.map(\.ext))
                }
                .disabled(selectedCount == totalCount && totalCount > 0)

                Button("Clear All") {
                    state.selectedFileTypes = []
                }
                .disabled(selectedCount == 0)
            }

            if counts.isEmpty {
                Text("No files loaded yet.").foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(counts) { item in
                            extensionChip(item)
                        }
                    }
                }

                if selectedCount > 0 {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(selectedCount) of \(totalCount) selected").font(.caption).foregroundStyle(.secondary)
                        ProgressView(value: Double(selectedCount), total: Double(max(totalCount, 1)))
                    }
                }
            }
        }
        .padding()
        .frame(width: 440, height: 480)
    }

    private func extensionChip(_ item: FileTypeCount) -> some View {
        let isSelected = state.selectedFileTypes.contains(item.ext)
        return Button {
            if isSelected {
                state.selectedFileTypes.remove(item.ext)
            } else {
                state.selectedFileTypes.insert(item.ext)
            }
        } label: {
            HStack {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                Text(".\(item.ext)").lineLimit(1)
                Spacer()
                Text("\(item.count)").font(.caption).foregroundStyle(.secondary)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 6).fill(isSelected ? Color.accentColor.opacity(0.15) : Color(nsColor: .controlBackgroundColor)))
        }
        .buttonStyle(.plain)
    }
}
