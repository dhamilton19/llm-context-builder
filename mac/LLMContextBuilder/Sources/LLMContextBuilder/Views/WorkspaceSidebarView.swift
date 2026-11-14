import SwiftUI

struct WorkspaceSidebarView: View {
    @Bindable var state: AppState

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 6) {
                Text("Project Context").font(.title2).fontWeight(.semibold)
                Text("Open a folder to start building your context.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                state.browseDirectory()
            } label: {
                HStack {
                    if state.loading {
                        ProgressView().controlSize(.small)
                        Text("Loading...")
                    } else {
                        Image(systemName: "folder.badge.plus")
                        Text("Open Folder")
                    }
                }
                .padding(.horizontal, 8)
            }
            .buttonStyle(RaisedButtonStyle(tinted: true))
            .disabled(state.loading)

            if !state.recentPaths.isEmpty {
                Divider().padding(.horizontal, 24)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Recent Projects")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 24)
                    ForEach(state.recentPaths.prefix(5)) { recent in
                        recentRow(recent)
                    }
                }
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private func recentRow(_ recent: RecentPath) -> some View {
        HStack {
            Button {
                state.openDirectory(recent.path)
            } label: {
                HStack {
                    Image(systemName: "folder")
                    Text(recent.name).lineLimit(1)
                    Spacer()
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                state.removeRecentPath(recent.path)
            } label: {
                Image(systemName: "xmark").font(.caption2).foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 4)
    }
}
