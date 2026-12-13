//
//  MobileAskTextField.swift
//  Bonsai World
//
//  Fixed-height UITextField for Ask. A plain UIViewRepresentable UITextField
//  expands in a VStack (huge white box) and remounts on layout — which drops
//  typing after one character on device/Simulator.
//  Paste of an image calls onPasteImage so BonsAI can attach a photo.
//

import SwiftUI
import UIKit

struct MobileAskTextField: UIViewRepresentable {
    @Binding var text: String
    var placeholder: String
    var isEnabled: Bool = true
    var onSubmit: (() -> Void)?
    /// When the grower pastes an image into the field (or clipboard image paste).
    var onPasteImage: ((Data) -> Void)? = nil

    private let fieldHeight: CGFloat = 36

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, onSubmit: onSubmit, onPasteImage: onPasteImage)
    }

    func makeUIView(context: Context) -> FixedHeightTextField {
        let field = FixedHeightTextField(fixedHeight: fieldHeight)
        field.delegate = context.coordinator
        field.pasteImageHandler = { [weak coordinator = context.coordinator] data in
            coordinator?.onPasteImage?(data)
        }
        field.placeholder = placeholder
        field.borderStyle = .none
        field.backgroundColor = .clear
        field.font = UIFont.preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = .label
        field.tintColor = .label
        field.returnKeyType = .send
        field.autocapitalizationType = .sentences
        field.autocorrectionType = .no
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.clearButtonMode = .whileEditing
        field.setContentHuggingPriority(.required, for: .vertical)
        field.setContentCompressionResistancePriority(.required, for: .vertical)
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(
            context.coordinator,
            action: #selector(Coordinator.editingChanged(_:)),
            for: .editingChanged
        )
        field.text = text
        context.coordinator.attach(field)
        return field
    }

    func updateUIView(_ field: FixedHeightTextField, context: Context) {
        context.coordinator.text = $text
        context.coordinator.onSubmit = onSubmit
        context.coordinator.onPasteImage = onPasteImage
        context.coordinator.attach(field)
        field.pasteImageHandler = { [weak coordinator = context.coordinator] data in
            coordinator?.onPasteImage?(data)
        }
        // Always reconcile with the binding. Skipping while first-responder left the
        // field empty after SwiftUI remounted the UIView mid-typing (keyboard /
        // composer height changes under Ask).
        if (field.text ?? "") != text {
            field.text = text
            if field.isFirstResponder,
               let end = field.position(from: field.endOfDocument, offset: 0) {
                field.selectedTextRange = field.textRange(from: end, to: end)
            }
        }
        field.isEnabled = isEnabled
        field.placeholder = placeholder
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: FixedHeightTextField, context: Context) -> CGSize? {
        let width = proposal.width ?? uiView.bounds.width
        return CGSize(width: width.isFinite ? width : 0, height: fieldHeight)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var text: Binding<String>
        var onSubmit: (() -> Void)?
        var onPasteImage: ((Data) -> Void)?
        private weak var field: UITextField?

        init(text: Binding<String>, onSubmit: (() -> Void)?, onPasteImage: ((Data) -> Void)?) {
            self.text = text
            self.onSubmit = onSubmit
            self.onPasteImage = onPasteImage
        }

        func attach(_ field: UITextField) {
            self.field = field
        }

        @objc func editingChanged(_ field: UITextField) {
            let value = field.text ?? ""
            if text.wrappedValue != value {
                text.wrappedValue = value
            }
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            onSubmit?()
            return true
        }
    }
}

/// Reports a fixed height so SwiftUI cannot stretch the Ask field.
final class FixedHeightTextField: UITextField {
    private let fixedHeight: CGFloat
    var pasteImageHandler: ((Data) -> Void)?

    init(fixedHeight: CGFloat) {
        self.fixedHeight = fixedHeight
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: fixedHeight)
    }

    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(paste(_:)), UIPasteboard.general.hasImages {
            return true
        }
        return super.canPerformAction(action, withSender: sender)
    }

    override func paste(_ sender: Any?) {
        if let image = UIPasteboard.general.image,
           let data = image.jpegData(compressionQuality: 0.92) ?? image.pngData() {
            pasteImageHandler?(data)
            return
        }
        super.paste(sender)
    }
}
