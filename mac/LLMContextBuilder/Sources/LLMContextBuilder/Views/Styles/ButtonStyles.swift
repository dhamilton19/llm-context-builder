import SwiftUI

/// Subtle raised/pressed button chrome, echoing the original app's
/// skeuomorphic gradient buttons without literally reproducing CSS.
struct RaisedButtonStyle: ButtonStyle {
    var tinted: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        LinearGradient(
                            colors: tinted
                                ? [Color.accentColor.opacity(0.9), Color.accentColor.opacity(0.75)]
                                : [Color(nsColor: .controlColor), Color(nsColor: .controlColor).opacity(0.85)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .shadow(color: .black.opacity(configuration.isPressed ? 0.05 : 0.15), radius: configuration.isPressed ? 1 : 3, y: configuration.isPressed ? 1 : 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
            )
            .foregroundStyle(tinted ? Color.white : Color.primary)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .offset(y: configuration.isPressed ? 1 : 0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

struct PrimaryPillButtonStyle: ButtonStyle {
    var disabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                Capsule().fill(disabled ? Color.gray.opacity(0.4) : Color.accentColor.opacity(configuration.isPressed ? 0.85 : 1))
            )
            .foregroundStyle(.white)
            .opacity(disabled ? 0.6 : 1)
    }
}
