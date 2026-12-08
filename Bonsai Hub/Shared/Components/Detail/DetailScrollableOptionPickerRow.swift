//
//  DetailScrollableOptionPickerRow.swift
//  Bonsai World
//
//  Optional-UUID picker with a scrollable popover — for long lists inside
//  a parent ScrollView (macOS menu pickers steal / block wheel scroll).
//

import SwiftUI

struct DetailScrollableOptionPickerRow: View {
    let label: String
    @Binding var selection: UUID?
    var placeholder: String
    let options: [DetailPickerOption]

    @State private var isPresented = false

    private var selectedName: String {
        DetailOptionPickerRow.displayName(for: selection, in: options)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(label)
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)

            Button {
                isPresented = true
            } label: {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text(selectedName.isEmpty ? placeholder : selectedName)
                        .font(FaloCardTypography.fieldValue)
                        .foregroundStyle(selectedName.isEmpty ? .secondary : .primary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    // Match macOS `.pickerStyle(.menu)` chrome (Style / Season / Health).
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(nsColor: .controlColor))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $isPresented, arrowEdge: .bottom) {
                popoverContent
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
        .accessibilityValue(selectedName.isEmpty ? placeholder : selectedName)
    }

    private var popoverContent: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                optionButton(title: placeholder, id: nil, isSelected: selection == nil)

                ForEach(options) { item in
                    optionButton(
                        title: item.name,
                        id: item.id,
                        isSelected: selection == item.id
                    )
                }
            }
            .padding(.vertical, FaloSpacing.xSmall)
        }
        .frame(minWidth: 220, idealWidth: 260, maxWidth: 320)
        .frame(maxHeight: 320)
    }

    private func optionButton(title: String, id: UUID?, isSelected: Bool) -> some View {
        Button {
            selection = id
            isPresented = false
        } label: {
            HStack(spacing: FaloSpacing.small) {
                Text(title)
                    .font(FaloTypography.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.vertical, FaloSpacing.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
