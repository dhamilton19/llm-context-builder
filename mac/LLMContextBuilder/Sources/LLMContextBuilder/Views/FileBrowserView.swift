import SwiftUI

struct FileBrowserView: View {
    @Bindable var state: AppState
    @FocusState.Binding var searchFocused: Bool
    @State private var showFilterSheet = false
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            searchField

            HStack(spacing: 6) {
                Button {
                    showFilterSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                        Text("Filter")
                        if !state.selectedFileTypes.isEmpty {
                            Text("\(state.selectedFileTypes.count)")
                                .font(.caption2)
                                .padding(.horizontal, 5)
                                .background(Capsule().fill(Color.accentColor))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .buttonStyle(RaisedButtonStyle(tinted: !state.selectedFileTypes.isEmpty))
                .popover(isPresented: $showFilterSheet) {
                    FilterSheetView(state: state)
                }

                Button("Expand All") { state.expandAll() }
                    .buttonStyle(RaisedButtonStyle())
                Button("Collapse All") { state.collapseAll() }
                    .buttonStyle(RaisedButtonStyle())

                Spacer()

                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("Settings")
                .buttonStyle(RaisedButtonStyle())
                .popover(isPresented: $showSettings) {
                    SettingsView(state: state)
                }

                Button(state.selections.isEmpty ? "Select All" : "Clear All") {
                    state.toggleAll()
                }
                .buttonStyle(RaisedButtonStyle())
            }
            .font(.caption)

            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(nsColor: .textBackgroundColor)))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(FileTreeView(state: state))
                .frame(maxHeight: .infinity)
        }
        .padding(12)
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Filter files...", text: $state.searchQuery)
                .textFieldStyle(.plain)
                .focused($searchFocused)
            if !state.searchQuery.isEmpty {
                Button {
                    state.searchQuery = ""
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(nsColor: .textBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }
}
