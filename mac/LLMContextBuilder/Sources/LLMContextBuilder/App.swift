import SwiftUI
import AppKit

@main
struct LLMContextBuilderApp: App {
    @State private var state = AppState()
    @State private var keyMonitor: KeyboardShortcutMonitor?

    var body: some Scene {
        WindowGroup {
            ContentView(state: state)
                .onAppear {
                    if keyMonitor == nil {
                        keyMonitor = KeyboardShortcutMonitor()
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: .openDirectoryShortcut)) { _ in
                    state.browseDirectory()
                }
        }
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open Directory...") {
                    NotificationCenter.default.post(name: .openDirectoryShortcut, object: nil)
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }
    }
}

/// Global key monitor for the shortcuts the original React hook exposed:
/// ⌘F (always, focus search), ⌘A / ⌘C (only when no text field has focus,
/// so native text editing isn't hijacked), Escape (always).
final class KeyboardShortcutMonitor {
    private var monitor: Any?

    init() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event) ?? event
        }
    }

    deinit {
        if let monitor { NSEvent.removeMonitor(monitor) }
    }

    private var isTextFieldFirstResponder: Bool {
        guard let responder = NSApp.keyWindow?.firstResponder else { return false }
        if responder is NSText { return true }
        if let view = responder as? NSView, view is NSTextView { return true }
        return false
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        let isCommand = event.modifierFlags.contains(.command)
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "f" where isCommand:
            NotificationCenter.default.post(name: .focusSearch, object: nil)
            return nil
        case "a" where isCommand && !isTextFieldFirstResponder:
            NotificationCenter.default.post(name: .selectAllShortcut, object: nil)
            return nil
        case "c" where isCommand && !isTextFieldFirstResponder:
            NotificationCenter.default.post(name: .copyShortcut, object: nil)
            return nil
        default:
            break
        }
        if event.keyCode == 53 { // Escape
            NotificationCenter.default.post(name: .escapeShortcut, object: nil)
        }
        return event
    }
}
