//
//  DuplicateFindInfoSheet.swift
//  Bonsai World
//
//  Duplicate Find — copies Find fields onto new Finds (new YAM codes).
//  Photos and display name are not copied — same idea as Duplicate Tree Info.
//

import SwiftUI

struct DuplicateFindInfoSheet: View {
    let findID: UUID
    /// Flush Edit draft on the Find before reading it for copy.
    var onPrepare: () -> Void = {}
    var onFinished: ([YamadoriFind]) -> Void = { _ in }

    @Environment(\.dismiss) private var dismiss
    @Environment(YamadoriService.self) private var yamadoriService

    @State private var count = 1
    @State private var errorMessage: String?

    private var source: YamadoriFind? { yamadoriService.getFind(id: findID) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let source {
                        Text(sourceLabel(source))
                            .font(FaloTypography.headline)
                    }
                    Text("Creates new Finds with new YAM codes. Species, evaluation, collection, and notes are copied. Display name and photos are not.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Copies") {
                    Stepper(value: $count, in: 1...99) {
                        Text(count == 1 ? "1 Find" : "\(count) Finds")
                            .font(FaloTypography.body)
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.statusCritical)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Duplicate Find")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Duplicate") { duplicate() }
                        .buttonStyle(.borderedProminent)
                        .disabled(source == nil)
                }
            }
        }
        .frame(minWidth: 400, minHeight: 280)
    }

    private func sourceLabel(_ find: YamadoriFind) -> String {
        let trimmed = find.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? find.yamadoriCode : "\(trimmed) · \(find.yamadoriCode)"
    }

    private func duplicate() {
        onPrepare()
        do {
            let created = try yamadoriService.duplicateFind(id: findID, count: count)
            onFinished(created)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
