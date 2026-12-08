//
//  ContextualHelpButton.swift
//  Bonsai World
//
//  Same Help glyph as iPhone: questionmark.circle alone — no extra chrome.
//

import SwiftUI

enum HelpGlyph {
    static let systemName = "questionmark.circle"
    static let font: Font = .system(size: 22, weight: .regular)
}

struct ContextualHelpButton: View {
    let title: String
    let message: String

    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Image(systemName: HelpGlyph.systemName)
                .font(HelpGlyph.font)
                .foregroundStyle(BonsaiWorldColors.accent)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help("Help")
        .accessibilityLabel("Help")
        .accessibilityHint(title)
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                Text(title)
                    .font(FaloTypography.sectionHeading)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(message)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .frame(maxWidth: 360, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(FaloSpacing.large)
            .frame(minWidth: 280, maxWidth: 400)
            .background(BonsaiWorldColors.canvas)
        }
    }
}
