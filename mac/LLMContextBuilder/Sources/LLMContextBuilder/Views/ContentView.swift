import SwiftUI

struct ContentView: View {
    @Bindable var state: AppState
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if let error = state.error {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.red.opacity(0.1))
            }

            GeometryReader { geo in
                HStack(spacing: 0) {
                    Group {
                        if state.hasDirectoryLoaded {
                            FileBrowserView(state: state, searchFocused: $searchFocused)
                        } else {
                            WorkspaceSidebarView(state: state)
                        }
                    }
                    .frame(width: geo.size.width * 0.4)

                    Divider()

                    PreviewPanelView(state: state)
                        .frame(width: geo.size.width * 0.6)
                }
            }
        }
        .background(
            LinearGradient(colors: [Color(nsColor: .windowBackgroundColor), Color(nsColor: .underPageBackgroundColor)], startPoint: .top, endPoint: .bottom)
        )
        .onReceive(NotificationCenter.default.publisher(for: .focusSearch)) { _ in
            searchFocused = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .selectAllShortcut)) { _ in
            guard !searchFocused else { return }
            state.toggleAll()
        }
        .onReceive(NotificationCenter.default.publisher(for: .copyShortcut)) { _ in
            guard !searchFocused else { return }
            state.copyToClipboard()
        }
        .onReceive(NotificationCenter.default.publisher(for: .escapeShortcut)) { _ in
            if searchFocused {
                state.searchQuery = ""
                searchFocused = false
            }
        }
    }
}

extension Notification.Name {
    static let openDirectoryShortcut = Notification.Name("openDirectoryShortcut")
    static let focusSearch = Notification.Name("focusSearch")
    static let selectAllShortcut = Notification.Name("selectAllShortcut")
    static let copyShortcut = Notification.Name("copyShortcut")
    static let escapeShortcut = Notification.Name("escapeShortcut")
}
