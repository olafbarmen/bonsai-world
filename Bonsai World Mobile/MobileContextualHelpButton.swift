//
//  MobileContextualHelpButton.swift
//  Bonsai World
//
//  Compact “?” help — short explanation on demand (Part 1.4).
//  Keeps pages focused; lengthy intro text lives behind this control.
//

import SwiftUI

struct MobileContextualHelpButton: View {
    let title: String
    let message: String

    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: "questionmark.circle")
                .font(.body.weight(.medium))
                .foregroundStyle(BonsaiWorldColors.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
