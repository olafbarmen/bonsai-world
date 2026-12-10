//
//  AddWorkSheet.swift
//  Bonsai World
//
//  Registers a completed Work entry on one Tree (Context Tools → Add Work).
//  Batch (multiple trees) and scheduling stay reserved for the future Work module.
//  Wiring work offers a follow-up Task to check / remove the wire.
//

import SwiftUI

struct AddWorkSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(WorkService.self) private var workService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ReferenceDataManager.self) private var referenceDataManager
    @Environment(TreeService.self) private var treeService
    @Environment(RepottingCareService.self) private var repottingCare
    @Environment(AppState.self) private var appState

    let treeID: UUID
    /// Pre-selects a Work Type, e.g. when completing a Task that needs the full form.
    var initialWorkTypeID: UUID?
    /// Pre-selects a Fertilizer Type when registering fertilizing Work from Care.
    var initialFertilizerTypeID: UUID?
    /// Links the resulting WorkRecord back to the Task that generated it (Blueprint §5.9).
    var scheduleID: UUID?
    var onSave: (WorkRecord) -> Void = { _ in }

    @State private var workTypeID: UUID?
    @State private var performedAt: Date = .now
    @State private var notes: String = ""
    @State private var fertilizerTypeID: UUID?
    @State private var soilMixID: UUID?
    @State private var didLoadSoil = false
    @State private var errorMessage: String?
    @State private var newFertilizerDraft: FertilizerTypeDraft?
    @State private var wireCheckPrompt: WireCheckPrompt?
    @State private var draftSaveTask: Task<Void, Never>?
    @State private var didRestoreFormDraft = false

    private var formDraftKey: String { "add-work-\(treeID.uuidString)" }

    init(
        treeID: UUID,
        initialWorkTypeID: UUID? = nil,
        initialFertilizerTypeID: UUID? = nil,
        scheduleID: UUID? = nil,
        onSave: @escaping (WorkRecord) -> Void = { _ in }
    ) {
        self.treeID = treeID
        self.initialWorkTypeID = initialWorkTypeID
        self.initialFertilizerTypeID = initialFertilizerTypeID
        self.scheduleID = scheduleID
        self.onSave = onSave
        _workTypeID = State(initialValue: initialWorkTypeID)
        _fertilizerTypeID = State(initialValue: initialFertilizerTypeID)
    }

    private var selectedWorkType: WorkType? {
        workTypeID.flatMap { workService.workType(id: $0) }
    }

    private var requiresFertilizer: Bool {
        selectedWorkType?.behaviour.requiresFertilizer ?? false
    }

    private var isWiringWork: Bool {
        guard let workTypeID else { return false }
        if workTypeID == CanonicalWorkTypeID.wiring { return true }
        return selectedWorkType?.name.caseInsensitiveCompare("Wiring") == .orderedSame
    }

    private var isRepotting: Bool {
        guard let workTypeID else { return false }
        return workService.isRepotting(workTypeID: workTypeID)
    }

    private var canChooseSoilMix: Bool {
        isRepotting && !referenceData.soilMixes.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Form {
                Section {
                    Picker("Work Type", selection: $workTypeID) {
                        Text("Choose…").tag(UUID?.none)
                        ForEach(WorkTypeCategory.allCases) { category in
                            let types = workService.workTypes(in: category)
                            if !types.isEmpty {
                                Section(category.title) {
                                    ForEach(types) { type in
                                        Text(type.name).tag(Optional(type.id))
                                    }
                                }
                            }
                        }
                    }

                    DatePicker("Date", selection: $performedAt, displayedComponents: [.date])
                }

                if requiresFertilizer {
                    Section {
                        HStack {
                            Picker("Fertilizer", selection: $fertilizerTypeID) {
                                Text("Choose…").tag(UUID?.none)
                                ForEach(referenceData.fertilizerTypes) { fertilizer in
                                    Text("\(fertilizer.displayName) — \(fertilizer.classificationSummary)")
                                        .tag(Optional(fertilizer.id))
                                }
                            }

                            Button {
                                newFertilizerDraft = referenceDataManager.blankFertilizerTypeDraft()
                            } label: {
                                Image(systemName: "plus.circle")
                            }
                            .buttonStyle(.borderless)
                            .help("Add a new fertilizer product")
                        }
                    }
                }

                if canChooseSoilMix {
                    Section("Soil Mix") {
                        Picker("Soil Mix", selection: $soilMixID) {
                            Text("None").tag(UUID?.none)
                            ForEach(referenceData.soilMixes) { mix in
                                Text(mix.name).tag(Optional(mix.id))
                            }
                        }
                    }
                }

                Section("Notes") {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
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

            HStack {
                Spacer()
                Button("Cancel") {
                    clearFormDraft()
                    dismiss()
                }
                    .keyboardShortcut(.cancelAction)
                Button("Save Work") { save() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(workTypeID == nil)
            }
            .padding(FaloSpacing.xLarge)
        }
        .frame(minWidth: 440, minHeight: 380)
        .navigationTitle("Add Work")
        .sheet(item: $newFertilizerDraft) { draft in
            FertilizerTypeEditorSheet(draft: draft) { created in
                fertilizerTypeID = created.id
            }
        }
        .onAppear {
            if !didRestoreFormDraft {
                restoreFormDraftIfNeeded()
                didRestoreFormDraft = true
            }
            guard !didLoadSoil else { return }
            if soilMixID == nil {
                soilMixID = treeService.getTree(id: treeID)?.soilMixID
            }
            didLoadSoil = true
        }
        .onChange(of: notes) { _, _ in scheduleFormDraftSave() }
        .onChange(of: workTypeID) { _, _ in scheduleFormDraftSave() }
        .onChange(of: performedAt) { _, _ in scheduleFormDraftSave() }
        .onChange(of: fertilizerTypeID) { _, _ in scheduleFormDraftSave() }
        .onChange(of: soilMixID) { _, _ in scheduleFormDraftSave() }
        .saveWhenLibraryCloses { flushFormDraftNow() }
        .sheet(item: $wireCheckPrompt) { prompt in
            WireCheckReminderSheet(
                treeID: prompt.treeID,
                wiredOn: prompt.wiredOn
            ) {
                dismiss()
            }
        }
    }

    private func save() {
        guard let workTypeID else { return }
        do {
            let record = try workService.registerWork(
                workTypeID: workTypeID,
                treeIDs: [treeID],
                performedAt: performedAt,
                notes: notes,
                fertilizerTypeID: requiresFertilizer ? fertilizerTypeID : nil,
                soilMixID: canChooseSoilMix ? soilMixID : nil,
                scheduleID: scheduleID
            )
            appState.libraryUndo.noteWorkCreated(record)
            let workName = referenceData.workType(id: workTypeID)?.name ?? "Work"
            let treeTitle = treeService.getTree(id: treeID).map { TreePresentation.title(for: $0) } ?? "Tree"
            LibraryActivityStore.shared.record(
                title: "Added work — \(workName)",
                detail: treeTitle,
                relatedTreeIDs: [treeID],
                relatedNames: [treeTitle]
            )
            if isRepotting {
                applyRepotToTree()
            }
            clearFormDraft()
            onSave(record)
            if isWiringWork {
                wireCheckPrompt = WireCheckPrompt(treeID: treeID, wiredOn: performedAt)
            } else {
                dismiss()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func scheduleFormDraftSave() {
        draftSaveTask?.cancel()
        draftSaveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            guard !Task.isCancelled else { return }
            FormDraftStore.save(makeFormDraftPayload(), key: formDraftKey)
        }
    }

    private func flushFormDraftNow() {
        draftSaveTask?.cancel()
        draftSaveTask = nil
        FormDraftStore.save(makeFormDraftPayload(), key: formDraftKey)
    }

    private func makeFormDraftPayload() -> AddWorkFormDraftPayload {
        AddWorkFormDraftPayload(
            workTypeID: workTypeID,
            performedAt: performedAt,
            notes: notes,
            fertilizerTypeID: fertilizerTypeID,
            soilMixID: soilMixID
        )
    }

    private func clearFormDraft() {
        draftSaveTask?.cancel()
        FormDraftStore.clear(key: formDraftKey)
    }

    private func restoreFormDraftIfNeeded() {
        guard let draft = FormDraftStore.load(AddWorkFormDraftPayload.self, key: formDraftKey) else {
            return
        }
        if workTypeID == nil { workTypeID = draft.workTypeID }
        performedAt = draft.performedAt
        notes = draft.notes
        if fertilizerTypeID == nil { fertilizerTypeID = draft.fertilizerTypeID }
        soilMixID = draft.soilMixID ?? soilMixID
    }

    /// Writes the tree's soil mix and last-repotted date, then moves the spring schedule.
    private func applyRepotToTree() {
        if canChooseSoilMix, var tree = treeService.getTree(id: treeID) {
            tree.soilMixID = soilMixID
            tree.modifiedDate = .now
            _ = try? treeService.updateTree(tree)
        }
        try? repottingCare.recordRepotCompleted(treeID: treeID, performedAt: performedAt)
    }
}

private struct WireCheckPrompt: Identifiable {
    let id = UUID()
    let treeID: UUID
    let wiredOn: Date
}
