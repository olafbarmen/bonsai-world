//
//  DetailEditableNumberRow.swift
//  Bonsai World
//
//  Label + number field for Falo Detail Edit Mode (same chrome as DetailEditableTextRow).
//

import SwiftUI

struct DetailEditableNumberRow: View {
    let label: String
    @Binding var value: Double
    var help: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(label)
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)

            TextField(label, value: $value, format: .number)
                .font(FaloCardTypography.fieldValue)
                .textFieldStyle(.roundedBorder)
                .labelsHidden()
                .help(help ?? label)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}
