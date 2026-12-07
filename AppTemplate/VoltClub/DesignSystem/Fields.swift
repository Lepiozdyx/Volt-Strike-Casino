import SwiftUI

/// Small label–value pair, like the fields printed on a ticket.
struct PassField: View {
    let label: String
    let value: String
    var color: Color = .white
    var alignment: HorizontalAlignment = .leading
    var body: some View {
        VStack(alignment: alignment, spacing: 3) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .heavy))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.45))
            Text(value)
                .font(.system(.headline, design: .serif).weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct VoltField: View {
    let icon: String
    let placeholder: String
    @Binding var text: String
    var secure = false
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil

    @State private var nativeFocus = false
    @State private var passwordVisible = false

    @FocusState private var swiftUIFocus: Bool

    private var usesNativeInput: Bool {
        secure || [.numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad].contains(keyboard)
    }

    private var focused: Bool { usesNativeInput ? nativeFocus : swiftUIFocus }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(focused ? Volt.cyan : Volt.text3)
                .frame(width: 20)
            if usesNativeInput {
                VoltTextInput(placeholder: placeholder, text: $text, keyboard: keyboard,
                              secure: secure && !passwordVisible, focused: $nativeFocus,
                              contentType: contentType ?? (keyboard == .phonePad ? .telephoneNumber : nil))
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .focused($swiftUIFocus)
                    .textContentType(keyboard == .emailAddress ? .emailAddress : nil)
                    .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                    .autocorrectionDisabled()
                    .foregroundStyle(.white)
            }
            if secure {
                Button {
                    passwordVisible.toggle()
                } label: {
                    Image(systemName: passwordVisible ? "eye.slash" : "eye")
                        .foregroundStyle(Volt.text2)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(passwordVisible ? "Hide \(placeholder.lowercased())" : "Show \(placeholder.lowercased())")
                .padding(.vertical, -10)
                .padding(.trailing, -10)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .frame(minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.05)))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(focused ? Volt.cyan.opacity(0.8) : Color.white.opacity(0.08), lineWidth: focused ? 1.5 : 1)
        )
        .shadow(color: focused ? Volt.cyan.opacity(0.3) : .clear, radius: 10)
        .animation(.easeOut(duration: 0.2), value: focused)
    }
}

