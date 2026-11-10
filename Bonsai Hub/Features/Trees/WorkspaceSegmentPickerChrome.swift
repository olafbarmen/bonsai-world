//
//  WorkspaceSegmentPickerChrome.swift
//  Bonsai World
//
//  Shared chrome for Trees list (My Trees / Former Trees) and Tree Detail
//  (Overview / Shaping) — same inset, air, and fixed segment width.
//

import SwiftUI

struct WorkspaceSegmentPickerChrome<Selection: Hashable>: View {
    let title: String
    @Binding var selection: Selection
    private let options: [(label: String, value: Selection)]

    init(
        title: String,
        selection: Binding<Selection>,
        options: [(label: String, value: Selection)]
    ) {
        self.title = title
        self._selection = selection
        self.options = options
    }

    var body: some View {
        // Fixed `Text` title — do not rely on `Picker(title:)` label. On macOS that
        // system label appears/moves when a VSplit list pane is resized taller, so
        // “Yamadori Trees” / “Trees” jumps under the segments.
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            Text(title)
                .font(.headline)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityAddTraits(.isHeader)

            Picker(title, selection: $selection) {
                ForEach(options, id: \.value) { option in
                    Text(option.label).tag(option.value)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: Self.segmentWidth)
            .accessibilityLabel(title)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, FaloSpacing.xLarge)
        .padding(.top, FaloSpacing.medium)
        .padding(.bottom, FaloSpacing.medium)
        .layoutPriority(1)
    }

    /// Fixed width so list and detail pickers match (maxWidth alone sizes to text).
    static var segmentWidth: CGFloat { 280 }
}
