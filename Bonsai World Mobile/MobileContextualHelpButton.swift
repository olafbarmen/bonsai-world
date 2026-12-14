//
//  MobileContextualHelpButton.swift
//  Bonsai World
//
//  One Help glyph everywhere: questionmark.circle alone — no toolbar chrome,
//  no capsule, not inside another button.
//

import SwiftUI

enum MobileHelpGlyph {
    static let systemName = "questionmark.circle"
    static let font: Font = .system(size: 22, weight: .regular)
}

struct MobileContextualHelpButton: View {
    let title: String
    let message: String

    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: MobileHelpGlyph.systemName)
                .font(MobileHelpGlyph.font)
                .foregroundStyle(BonsaiWorldColors.accent)
                // Narrow chrome so trailing “New …” cannot swallow the glyph.
                .frame(width: 28, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Help")
        .accessibilityHint(title)
        .sheet(isPresented: $isPresented) {
            NavigationStack {
                ScrollView {
                    Text(message)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(FaloSpacing.large)
                }
                .background(BonsaiWorldColors.canvas)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { isPresented = false }
                    }
                }
                .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
            }
            .presentationDetents([.medium, .large])
            .tint(BonsaiWorldColors.accent)
            .preferredColorScheme(.light)
        }
    }
}

/// Trailing Help + page action in one toolbar slot (My Trees rhythm).
/// Separate `.topBarTrailing` items merge on iPhone and bury Help inside New.
struct MobileToolbarHelpAndAction<ActionLabel: View>: View {
    var helpTitle: String
    var helpMessage: String
    var actionAccessibilityLabel: String
    var action: () -> Void
    @ViewBuilder var actionLabel: () -> ActionLabel

    var body: some View {
        HStack(spacing: FaloSpacing.medium) {
            MobileContextualHelpButton(title: helpTitle, message: helpMessage)
            Button(action: action) {
                actionLabel()
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(actionAccessibilityLabel)
        }
    }
}
