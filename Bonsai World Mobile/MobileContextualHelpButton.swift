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
                .frame(width: 44, height: 44)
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
