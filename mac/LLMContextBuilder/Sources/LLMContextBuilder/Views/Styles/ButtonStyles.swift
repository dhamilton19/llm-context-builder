import SwiftUI

/// Flat, quiet button: a soft tinted fill that darkens on press. The tinted
/// variant is the accent-colored call to action.
struct RaisedButtonStyle: ButtonStyle {
    var tinted: Bool = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(
                        tinted
                            ? Color.accentColor.opacity(configuration.isPressed ? 0.8 : 1)
                            : Color.primary.opacity(configuration.isPressed ? 0.12 : 0.06)
                    )
            )
            .foregroundStyle(tinted ? Color.white : Color.primary)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct PrimaryPillButtonStyle: ButtonStyle {
    var disabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(disabled ? Color.primary.opacity(0.07) : Color.accentColor.opacity(configuration.isPressed ? 0.8 : 1))
            )
            .foregroundStyle(disabled ? Color.secondary : Color.white)
    }
}
