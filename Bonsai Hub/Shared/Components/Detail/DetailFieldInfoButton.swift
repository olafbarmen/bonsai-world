//
//  DetailFieldInfoButton.swift
//  Bonsai World
//
//  Compact ⓘ affordance for derived / inherited field labels.
//  Mac: hover shows help. Keep copy short — what it is + where to change it.
//

import SwiftUI

struct DetailFieldInfoButton: View {
    let help: String

    var body: some View {
        Image(systemName: "info.circle")
            .font(.caption)
            .foregroundStyle(.secondary)
            .help(help)
            .accessibilityLabel("More information")
            .accessibilityHint(help)
    }
}

#Preview {
    HStack(spacing: FaloSpacing.xSmall) {
        Text("Effective mode")
            .font(FaloCardTypography.fieldLabel)
            .foregroundStyle(.secondary)
        DetailFieldInfoButton(
            help: "The watering mode in force for this tree. Adjust with Collection or Override above."
        )
    }
    .padding()
}
