//
//  AddJournalView.swift
//  Bonsai World
//
//  Registers or edits a Journal entry on one Tree (same fields as Mac).
//

import SwiftUI

struct AddJournalView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let treeID: UUID
    /// When set, Save updates this entry instead of creating a new one.
    var existingEntry: JournalEntry? = nil

    @State private var recordedAt: Date = .now
    @State private var text: String = ""
    @State private var isBeforeOwnership = false
    @State private var errorMessage: String?
    @State private var didLoadExisting = false

    private var isEditing: Bool { existingEntry != nil }

    private var canSave: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Date", selection: $recordedAt, displayedComponents: [.date])
                    Toggle("Before ownership", isOn: $isBeforeOwnership)
                }

                Section {
                    TextField("Journal note", text: $text, axis: .vertical)
                        .lineLimit(5...12)
                } footer: {
                    Text(
                        isBeforeOwnership
                            ? "Use for what you know about this tree before it entered your care."
                            : "Narrative note — not a substitute for Work, Measurement, or Photo."
                    )
                    .font(FaloTypography.caption)
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(BonsaiWorldColors.statusCritical)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isEditing ? "Edit Journal" : "Add Journal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear { loadExistingIfNeeded() }
        }
    }

    private func loadExistingIfNeeded() {
        guard !didLoadExisting, let existingEntry else { return }
        recordedAt = existingEntry.recordedAt
        text = existingEntry.text
        isBeforeOwnership = existingEntry.isBeforeOwnership
        didLoadExisting = true
    }

    private func save() {
        if var existing = existingEntry {
            existing.recordedAt = recordedAt
            existing.text = text
            existing.isBeforeOwnership = isBeforeOwnership
            guard library.updateJournalEntry(existing) != nil else {
                errorMessage = "Write a journal note before saving."
                return
            }
        } else {
            guard library.addJournalEntry(
                treeID: treeID,
                recordedAt: recordedAt,
                text: text,
                isBeforeOwnership: isBeforeOwnership
            ) != nil else {
                errorMessage = "Write a journal note before saving."
                return
            }
        }
        dismiss()
    }
}
