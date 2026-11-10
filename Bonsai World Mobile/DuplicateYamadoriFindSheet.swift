//
//  DuplicateYamadoriFindSheet.swift
//  Bonsai World
//
//  Duplicate Find — copies Find fields; new YAM codes; no name or photos.
//

import SwiftUI

struct DuplicateYamadoriFindSheet: View {
    let findID: UUID
    var onFinished: ([YamadoriFind]) -> Void = { _ in }

    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var count = 1

    private var source: YamadoriFind? { library.yamadoriFind(id: findID) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let source {
                        Text(sourceLabel(source))
                            .font(FaloTypography.caption.weight(.semibold))
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    Text("Creates new Finds with new YAM codes. Species, evaluation, collection, and notes are copied. Display name and photos are not.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }

                Section("Copies") {
                    Stepper(value: $count, in: 1...99) {
                        Text(count == 1 ? "1 Find" : "\(count) Finds")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .accessibilityLabel("Number of copies")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Duplicate Find")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Duplicate") { duplicate() }
                        .fontWeight(.semibold)
                        .disabled(source == nil)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        }
    }

    private func sourceLabel(_ find: YamadoriFind) -> String {
        let trimmed = find.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? find.yamadoriCode : "\(trimmed) · \(find.yamadoriCode)"
    }

    private func duplicate() {
        let created = library.duplicateYamadoriFind(id: findID, count: count)
        onFinished(created)
        dismiss()
    }
}
