//
//  AddJournalSheet.swift
//  Bonsai World
//
//  Registers or edits a Journal entry on one Tree (Context Tools → Add Journal,
//  or Edit from View Tree History).
//

import SwiftUI

struct AddJournalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(JournalService.self) private var journalService

    let treeID: UUID
    /// When set, Save updates this entry instead of creating a new one.
    var existingEntry: JournalEntry? = nil
    var onSave: (JournalEntry) -> Void = { _ in }

    @State private var recordedAt: Date = .now
    @State private var text: String = ""
    @State private var isBeforeOwnership = false
    @State private var errorMessage: String?
    @State private var didLoadExisting = false

    private var isEditing: Bool { existingEntry != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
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
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .frame(minWidth: 420, minHeight: 360)
        .navigationTitle(isEditing ? "Edit Journal" : "Add Journal")
        .onAppear { loadExistingIfNeeded() }
    }

    private func loadExistingIfNeeded() {
        guard !didLoadExisting, let existingEntry else { return }
        recordedAt = existingEntry.recordedAt
        text = existingEntry.text
        isBeforeOwnership = existingEntry.isBeforeOwnership
        didLoadExisting = true
    }

    private func save() {
        do {
            if var existing = existingEntry {
                existing.recordedAt = recordedAt
                existing.text = text.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.isBeforeOwnership = isBeforeOwnership
                let saved = try journalService.updateEntry(existing)
                onSave(saved)
            } else {
                let entry = try journalService.registerEntry(
                    treeID: treeID,
                    recordedAt: recordedAt,
                    text: text,
                    isBeforeOwnership: isBeforeOwnership
                )
                onSave(entry)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
