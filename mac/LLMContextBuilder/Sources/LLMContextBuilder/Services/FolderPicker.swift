import AppKit

enum FolderPicker {
    static func pickDirectory() -> String? {
        let panel = NSOpenPanel()
        panel.title = "Select Project Directory"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        return panel.runModal() == .OK ? panel.url?.path : nil
    }
}
