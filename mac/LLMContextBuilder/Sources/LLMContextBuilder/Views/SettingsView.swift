import SwiftUI

/// Choose which dot-folders (e.g. `.git`, `.github`) are hidden from the tree.
struct SettingsView: View {
    @Bindable var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var newFolder = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Hidden Folders").font(.headline)
                Spacer()
                Button("Done") { dismiss() }
            }
            Text("Checked folders are hidden at any depth. Unchecked dot-folders are shown.")
                .font(.caption).foregroundStyle(.secondary)

            if state.hideableFolders.isEmpty {
                Text("No dot-folders found in this project.").foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(state.hideableFolders, id: \.self) { name in
                            Toggle(name, isOn: binding(for: name))
                                .toggleStyle(.checkbox)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            HStack {
                TextField("Add folder name (e.g. .cache)", text: $newFolder)
                    .onSubmit(add)
                Button("Add", action: add)
                    .disabled(newFolder.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding()
        .frame(width: 320, height: 380)
    }

    private func binding(for name: String) -> Binding<Bool> {
        Binding(
            get: { state.hiddenFolders.contains(name) },
            set: { hide in
                if hide { state.hiddenFolders.insert(name) } else { state.hiddenFolders.remove(name) }
            })
    }

    private func add() {
        let name = newFolder.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        state.hiddenFolders.insert(name)
        newFolder = ""
    }
}
