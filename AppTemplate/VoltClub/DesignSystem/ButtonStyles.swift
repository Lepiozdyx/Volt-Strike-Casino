import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.fillsActionRow) private var fillsActionRow
    var compact = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(compact ? .subheadline : .body).weight(.semibold))
            .tracking(0.3)
            .foregroundStyle(Volt.ink)
            .padding(.vertical, compact ? 11 : 16)
            .padding(.horizontal, 18)
            .multilineTextAlignment(.center)
            .frame(maxWidth: !compact || fillsActionRow ? .infinity : nil,
                   minHeight: fillsActionRow ? 44 : nil, maxHeight: fillsActionRow ? .infinity : nil)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Volt.goldGradient))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.fillsActionRow) private var fillsActionRow
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline).weight(.semibold))
            .tracking(0.3)
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: fillsActionRow ? 44 : nil,
                   maxHeight: fillsActionRow ? .infinity : nil)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(configuration.isPressed ? 0.1 : 0.04)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Volt.gold.opacity(0.45), lineWidth: 0.75))
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

