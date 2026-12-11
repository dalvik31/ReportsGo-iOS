import SwiftUI

struct PrimaryButton: ButtonStyle {
    var isCompact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonBody(
            configuration: configuration,
            isCompact: isCompact
        )
    }

    private struct PrimaryButtonBody: View {
        @Environment(\.isEnabled) private var isEnabled
        let configuration: Configuration
        let isCompact: Bool

        var body: some View {
            configuration.label
                .padding(.vertical, isCompact ? 8 : 16)
                .padding(.horizontal, isCompact ? 14 : 16)
                .font(isCompact ? .subheadline : .headline)
                .frame(maxWidth: isCompact ? nil : .infinity)
                .background(backgroundColor)
                .foregroundStyle(foregroundColor)
                .cornerRadius(10)
                .scaleEffect(configuration.isPressed ? 0.90 : 1.0)
                .animation(.easeOut(duration: 0.3), value: configuration.isPressed)
        }

        private var backgroundColor: Color {
            if isEnabled {
                return configuration.isPressed ? Color.PrimaryBlack.opacity(0.8) : Color.PrimaryBlack
            } else {
                return Color.gray
            }
        }

        private var foregroundColor: Color {
            isEnabled ? Color.PrimaryWhite : Color.PrimaryWhite.opacity(0.7)
        }
    }
}
