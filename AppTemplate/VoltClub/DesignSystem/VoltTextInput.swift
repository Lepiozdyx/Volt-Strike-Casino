import SwiftUI

/// Keeps a single text field and its selection when password masking changes.
struct VoltTextInput: UIViewRepresentable {
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var secure = false
    var focused: Binding<Bool>? = nil
    var contentType: UITextContentType? = nil
    var font: UIFont = .preferredFont(forTextStyle: .body)
    var alignment: NSTextAlignment = .natural
    var inputLabel: String? = nil

    func makeCoordinator() -> Coordinator { Coordinator(input: self) }

    func makeUIView(context: Context) -> TextInput {
        let field = TextInput()
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changeText(_:)), for: .editingChanged)
        field.keyboardType = keyboard
        field.isSecureTextEntry = secure
        field.textContentType = contentType
        field.returnKeyType = secure ? .done : .default
        field.autocapitalizationType = .none
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.textColor = .white
        field.tintColor = UIColor(Volt.cyan)
        field.adjustsFontForContentSizeCategory = true
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        switch keyboard {
        case .numberPad, .decimalPad, .phonePad, .asciiCapableNumberPad:
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            toolbar.items = [
                UIBarButtonItem(systemItem: .flexibleSpace),
                UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak field] _ in
                    field?.resignFirstResponder()
                })
            ]
            field.inputAccessoryView = toolbar
        default:
            break
        }
        return field
    }

    func updateUIView(_ field: TextInput, context: Context) {
        context.coordinator.input = self
        field.font = font
        field.textAlignment = alignment
        field.placeholder = placeholder
        field.accessibilityLabel = inputLabel ?? placeholder
        if field.textContentType != contentType {
            field.textContentType = contentType
        }
        if field.isSecureTextEntry != secure {
            let range = field.selectedTextRange.map {
                (field.offset(from: field.beginningOfDocument, to: $0.start),
                 field.offset(from: field.beginningOfDocument, to: $0.end))
            }
            field.isSecureTextEntry = secure
            field.text = text
            if let (start, end) = range,
               let lower = field.position(from: field.beginningOfDocument, offset: start),
               let upper = field.position(from: field.beginningOfDocument, offset: end) {
                field.selectedTextRange = field.textRange(from: lower, to: upper)
            }
        } else if field.text != text {
            field.text = text
        }
        if let focused {
            field.requestedFocus = focused.wrappedValue
            field.applyRequestedFocus()
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TextInput, context: Context) -> CGSize? {
        let naturalSize = uiView.intrinsicContentSize
        return CGSize(width: proposal.width ?? naturalSize.width, height: naturalSize.height)
    }

    final class TextInput: UITextField {
        var requestedFocus = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            applyRequestedFocus()
        }

        func applyRequestedFocus() {
            guard window != nil, requestedFocus != isFirstResponder else { return }
            DispatchQueue.main.async { [weak self] in
                guard let self, window != nil, requestedFocus != isFirstResponder else { return }
                if requestedFocus { becomeFirstResponder() }
                else { resignFirstResponder() }
            }
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var input: VoltTextInput

        init(input: VoltTextInput) { self.input = input }

        @objc func changeText(_ field: UITextField) {
            input.text = field.text ?? ""
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            setFocus(true, in: textField)
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            setFocus(false, in: textField)
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }

        private func setFocus(_ focused: Bool, in field: UITextField) {
            (field as? TextInput)?.requestedFocus = focused
            guard let binding = input.focused, binding.wrappedValue != focused else { return }
            binding.wrappedValue = focused
        }
    }
}

func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
