//
//  YamadoriCollectSheet.swift
//  Bonsai World
//

import SwiftUI

/// Payload for presenting Mark Collected — use with `.sheet(item:)` so find IDs are not lost.
struct YamadoriCollectRequest: Identifiable, Hashable {
    let id: UUID
    let findIDs: [UUID]

    init(findIDs: [UUID]) {
        self.id = UUID()
        self.findIDs = findIDs
    }
}

struct YamadoriCollectSheet: View {
    let findIDs: [UUID]
    /// Called once after a successful collect with the last created Yamadori Tree
    /// (used for navigation to Yamadori Trees).
    var onCollected: ((Tree) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(YamadoriService.self) private var yamadoriService
    @Environment(ReferenceDataService.self) private var referenceData

    @State private var locationID: UUID?
    @State private var copyImages = true
    @State private var collectionNotes = ""
    @State private var errorMessage: String?
    /// When set, OK dismisses after a partial-success summary.
    @State private var shouldDismissAfterAlert = false
    @State private var pendingCollectedTree: Tree?

    init(findID: UUID, onCollected: ((Tree) -> Void)? = nil) {
        self.findIDs = [findID]
        self.onCollected = onCollected
    }

    init(findIDs: [UUID], onCollected: ((Tree) -> Void)? = nil) {
        self.findIDs = findIDs
        self.onCollected = onCollected
    }

    private var finds: [YamadoriFind] {
        findIDs.compactMap { yamadoriService.getFind(id: $0) }
            .filter(\.status.isUncollected)
    }

    private var eligibleFinds: [YamadoriFind] {
        finds.filter { $0.genusID != nil && $0.speciesID != nil }
    }

    private var skippedMissingSpeciesCount: Int {
        finds.count - eligibleFinds.count
    }

    private var isBatch: Bool {
        findIDs.count > 1
    }

    private var isCollecting: Bool {
        yamadoriService.isCollectBatchRunning
    }

    private var acquisitionMethodID: UUID? {
        referenceData.acquisitionMethods.first {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare("Yamadori") == .orderedSame
        }?.id
    }

    private var treeStageID: UUID? {
        referenceData.treeStages.first {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(TreeStageFertilizerMapping.defaultYamadoriTreeStageName) == .orderedSame
        }?.id
    }

    var body: some View {
        NavigationStack {
            Form {
                if findIDs.isEmpty {
                    Section {
                        Text("No findings were passed to Mark Collected. Close and try again from the list.")
                            .foregroundStyle(.secondary)
                    }
                } else if finds.isEmpty, !isCollecting {
                    Section {
                        Text("None of the selected findings are still uncollected.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    findSummarySection

                    Section("Yamadori Tree") {
                        Picker("Location", selection: $locationID) {
                            Text("Select Location").tag(Optional<UUID>.none)
                            ForEach(referenceData.locations) { location in
                                Text(location.name).tag(Optional(location.id))
                            }
                        }
                        .disabled(isCollecting)
                        Toggle("Copy Photos", isOn: $copyImages)
                            .disabled(isCollecting)
                        TextField("Collection Notes", text: $collectionNotes, axis: .vertical)
                            .lineLimit(2...4)
                            .disabled(isCollecting)
                    }

                    if isCollecting {
                        Section {
                            let total = max(yamadoriService.collectBatchTotal, 1)
                            ProgressView(
                                value: Double(yamadoriService.collectBatchCompleted),
                                total: Double(total)
                            ) {
                                Text("Collecting \(yamadoriService.collectBatchCompleted) of \(yamadoriService.collectBatchTotal)…")
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(findIDs.count > 1 ? "Mark Collected (\(findIDs.count))" : "Mark Collected")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(isCollecting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(collectButtonTitle) {
                        collectSync()
                    }
                    .disabled(locationID == nil || eligibleFinds.isEmpty || isCollecting)
                }
            }
            .alert("Could Not Collect", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 {
                    errorMessage = nil
                    if shouldDismissAfterAlert {
                        shouldDismissAfterAlert = false
                        if let tree = pendingCollectedTree {
                            onCollected?(tree)
                            pendingCollectedTree = nil
                        }
                        dismiss()
                    }
                } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .interactiveDismissDisabled(isCollecting)
        }
        .frame(minWidth: 440, minHeight: 400)
    }

    @ViewBuilder
    private var findSummarySection: some View {
        Section {
            if isBatch {
                LabeledContent("Selected", value: "\(findIDs.count)")
                LabeledContent("Uncollected", value: "\(finds.count)")
                LabeledContent("Ready", value: "\(eligibleFinds.count)")
                if skippedMissingSpeciesCount > 0 {
                    LabeledContent("Skipped", value: "\(skippedMissingSpeciesCount) missing genus/species")
                }
            } else if let find = finds.first {
                LabeledContent("Code", value: find.yamadoriCode)
                LabeledContent("Status", value: find.status.title)
            }
        } header: {
            Text(isBatch ? "Findings" : "Find")
        } footer: {
            if isBatch {
                Text("Creates a Yamadori Tree for each ready finding, using the same Location, photos setting, and notes. Findings without genus and species are skipped.")
            } else {
                Text("Creates a Yamadori Tree with this YAM code. You can move it to My Trees when ready.")
            }
        }
    }

    private var collectButtonTitle: String {
        if isCollecting { return "Collecting…" }
        if isBatch {
            return "Collect \(eligibleFinds.count)"
        }
        return "Collect"
    }

    /// Runs on the service. Uses the sheet’s frozen `findIDs` (not live selection).
    private func collectSync() {
        // Resolve from the request IDs only — never from table selection.
        let targets: [YamadoriFind] = findIDs.compactMap { id in
            guard let find = yamadoriService.getFind(id: id), find.status.isUncollected else { return nil }
            guard find.genusID != nil, find.speciesID != nil else { return nil }
            return find
        }
        guard !targets.isEmpty else {
            errorMessage = YamadoriServiceError.genusAndSpeciesRequired.localizedDescription
            return
        }
        guard let acquisitionMethodID else {
            errorMessage = YamadoriServiceError.acquisitionMethodRequired.localizedDescription
            return
        }
        guard let treeStageID else {
            errorMessage = YamadoriServiceError.treeStageRequired.localizedDescription
            return
        }

        var draft = YamadoriCollectDraft()
        draft.locationID = locationID
        draft.copyImages = copyImages
        draft.collectionNotes = collectionNotes

        var namesByFindID: [UUID: (genus: String, species: String, cultivar: String?)] = [:]
        for find in targets {
            let genusName = find.genusID.flatMap { referenceData.genus(id: $0)?.name } ?? ""
            let speciesName = find.speciesID.flatMap { referenceData.species(id: $0)?.name } ?? ""
            let cultivarName = find.cultivarID.flatMap { referenceData.cultivar(id: $0)?.name }
            namesByFindID[find.id] = (genusName, speciesName, cultivarName)
        }

        let ids = targets.map(\.id)
        let result = yamadoriService.markCollectedBatch(
            findIDs: ids,
            draft: draft,
            acquisitionMethodID: acquisitionMethodID,
            treeStageID: treeStageID,
            namesByFindID: namesByFindID,
            validLocationIDs: Set(referenceData.locations.map(\.id))
        )

        if result.failures.isEmpty {
            if let lastTree = result.trees.last {
                onCollected?(lastTree)
            }
            dismiss()
            return
        }

        if result.collectedCount > 0 {
            let preview = result.failures.prefix(8).map { "\($0.code): \($0.message)" }.joined(separator: "\n")
            let more = result.failures.count > 8 ? "\n…" : ""
            pendingCollectedTree = result.trees.last
            errorMessage = "Collected \(result.collectedCount) of \(ids.count).\n\nCould not collect \(result.failures.count):\n\(preview)\(more)"
            shouldDismissAfterAlert = true
        } else {
            errorMessage = result.failures.map { "\($0.code): \($0.message)" }.joined(separator: "\n")
            shouldDismissAfterAlert = false
            pendingCollectedTree = nil
        }
    }
}
