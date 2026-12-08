//
//  YamadoriTransferSheet.swift
//  Bonsai World
//

import SwiftUI

struct YamadoriTransferSheet: View {
    let findID: UUID
    var nurseryTreeID: UUID?
    /// Nursery tree whose Find is gone. Does not update any other tree's Find.
    var movesTreeWithoutFind: Bool = false
    var onTransferred: ((Tree) -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Environment(YamadoriService.self) private var yamadoriService
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData

    @State private var locationID: UUID?
    @State private var nickname = ""
    @State private var transferNotes = ""
    @State private var copyImages = true
    @State private var errorMessage: String?

    private var find: YamadoriFind? {
        guard !movesTreeWithoutFind else { return nil }
        return yamadoriService.getFind(id: findID)
    }

    private var orphanTree: Tree? {
        guard movesTreeWithoutFind else { return nil }
        return treeService.getTree(id: nurseryTreeID ?? findID)
    }

    private var resolvedNurseryTreeID: UUID? {
        nurseryTreeID ?? yamadoriService.nurseryTreeID(forFindID: findID)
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
                if let find {
                    Section {
                        LabeledContent("Code", value: find.yamadoriCode)
                        LabeledContent("Status", value: find.status.title)
                    } header: {
                        Text("Find")
                    } footer: {
                        Text("Assigns a new Bonsai Name and moves this Yamadori Tree to My Trees. The YAM code stays on the Find as history.")
                    }

                    myTreesSection(
                        keepsCurrentLocation: find.linkedTreeID != nil
                            && treeService.getTree(id: find.linkedTreeID!) != nil,
                        currentName: find.yamadoriCode,
                        showsCopyPhotos: true
                    )
                } else if let orphanTree {
                    Section {
                        LabeledContent("Code", value: orphanTree.bonsaiName)
                    } footer: {
                        Text("Assigns a new Bonsai Name and moves this Yamadori Tree to My Trees.")
                    }

                    myTreesSection(
                        keepsCurrentLocation: referenceData.locations.contains { $0.id == orphanTree.locationID },
                        currentName: orphanTree.bonsaiName,
                        showsCopyPhotos: false
                    )
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Move to My Trees")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Move") { transfer() }
                }
            }
            .alert("Could Not Move", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
        .frame(minWidth: 440, minHeight: 420)
        .onAppear {
            if let findID = find?.id {
                _ = try? yamadoriService.healOrphanTreeLink(
                    id: findID,
                    preferredNurseryTreeID: resolvedNurseryTreeID
                )
            }
        }
    }

    @ViewBuilder
    private func myTreesSection(
        keepsCurrentLocation: Bool,
        currentName: String,
        showsCopyPhotos: Bool
    ) -> some View {
        Section("My Trees") {
            if keepsCurrentLocation {
                LabeledContent("Current Name", value: currentName)
            }
            Picker("Location", selection: $locationID) {
                if keepsCurrentLocation {
                    Text("Keep Current Location").tag(Optional<UUID>.none)
                } else {
                    Text("Select Location").tag(Optional<UUID>.none)
                }
                ForEach(referenceData.locations) { location in
                    Text(location.name).tag(Optional(location.id))
                }
            }
            TextField("Nickname", text: $nickname)
            if showsCopyPhotos {
                Toggle("Copy Photos", isOn: $copyImages)
            }
            TextField("Transfer Notes", text: $transferNotes, axis: .vertical)
                .lineLimit(2...4)
        }
    }

    private func transfer() {
        if movesTreeWithoutFind {
            transferOrphanTree()
            return
        }
        guard let find else {
            errorMessage = "Could not find the Yamadori Find linked to this tree."
            return
        }
        let linkedExists = find.linkedTreeID.flatMap { treeService.getTree(id: $0) } != nil
        if !linkedExists, locationID == nil {
            errorMessage = YamadoriServiceError.locationRequired.localizedDescription
            return
        }
        guard find.genusID != nil, find.speciesID != nil else {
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

        let genusName = find.genusID.flatMap { id in
            referenceData.genus(id: id)?.name
        } ?? ""
        // Species.name is the full binomial in Reference Data — use epithet for Bonsai Name
        // (same rule as Add Tree), so Larix decidua → LAR-DEC, not LAR-LAR.
        let speciesName: String = {
            guard let species = find.speciesID.flatMap({ referenceData.species(id: $0) }) else {
                return ""
            }
            let epithet = species.epithet
            return epithet.isEmpty ? species.name : epithet
        }()
        let cultivarName = find.cultivarID.flatMap { id in
            referenceData.cultivar(id: id)?.name
        }

        var draft = YamadoriTransferDraft()
        draft.locationID = locationID
        draft.nickname = nickname
        draft.transferNotes = transferNotes
        draft.copyImages = copyImages

        let beforeFind = yamadoriService.getFind(id: find.id)
        let beforeTree = beforeFind?.linkedTreeID.flatMap { treeService.getTree(id: $0) }
        do {
            let tree = try yamadoriService.transferToTree(
                id: find.id,
                draft: draft,
                acquisitionMethodID: acquisitionMethodID,
                treeStageID: treeStageID,
                genusName: genusName,
                speciesName: speciesName,
                cultivarName: cultivarName,
                validLocationIDs: Set(referenceData.locations.map(\.id)),
                preferredNurseryTreeID: resolvedNurseryTreeID
            )
            if let beforeFind, let afterFind = yamadoriService.getFind(id: find.id) {
                appState.libraryUndo.noteTransfer(
                    beforeFind: beforeFind,
                    beforeTree: beforeTree,
                    afterFind: afterFind,
                    afterTree: tree
                )
            }
            onTransferred?(tree)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func transferOrphanTree() {
        guard let tree = orphanTree else {
            errorMessage = "Could not find the Yamadori Tree."
            return
        }
        let keepsLocation = referenceData.locations.contains { $0.id == tree.locationID }
        if !keepsLocation, locationID == nil {
            errorMessage = YamadoriServiceError.locationRequired.localizedDescription
            return
        }
        guard tree.genusID != nil, tree.speciesID != nil else {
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

        let genusName = tree.genusID.flatMap { referenceData.genus(id: $0)?.name } ?? ""
        let speciesName: String = {
            guard let species = tree.speciesID.flatMap({ referenceData.species(id: $0) }) else {
                return ""
            }
            let epithet = species.epithet
            return epithet.isEmpty ? species.name : epithet
        }()
        let cultivarName = tree.cultivarID.flatMap { referenceData.cultivar(id: $0)?.name }

        var draft = YamadoriTransferDraft()
        draft.locationID = locationID
        draft.nickname = nickname
        draft.transferNotes = transferNotes
        draft.copyImages = false

        do {
            let updated = try yamadoriService.graduateOrphanNurseryTree(
                treeID: tree.id,
                draft: draft,
                acquisitionMethodID: acquisitionMethodID,
                treeStageID: treeStageID,
                genusName: genusName,
                speciesName: speciesName,
                cultivarName: cultivarName,
                validLocationIDs: Set(referenceData.locations.map(\.id))
            )
            let membership = Set(treeService.collections(for: updated.id).filter(\.isManual).map(\.id))
            appState.libraryUndo.noteTreeEdit(
                beforeTree: tree,
                afterTree: updated,
                beforeMembership: membership,
                afterMembership: membership
            )
            onTransferred?(updated)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
