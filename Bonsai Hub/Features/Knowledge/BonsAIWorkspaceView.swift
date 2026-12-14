//
//  BonsAIWorkspaceView.swift
//  Bonsai World
//
//  Knowledge → BonsAI — ChatGPT-style: dialog list + conversation.
//

import SwiftUI

struct BonsAIWorkspaceView: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(WorkService.self) private var workService
    @Environment(JournalService.self) private var journalService
    @Environment(ImageImportService.self) private var imageImportService
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService

    private var store: BonsAIDialogStore { BonsAIDialogStore.shared }
    @State private var compose = BonsAIComposeSession()
    @State private var saveError: String?
    /// Force list refresh when the shared store mutates.
    @State private var dialogsRevision = 0

    var body: some View {
        HSplitView {
            dialogsColumn
                .frame(minWidth: 220, idealWidth: 260, maxWidth: 320)

            detailColumn
                .frame(minWidth: 420)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .bonsaiWorkspaceNavigationTitle("BonsAI")
        // Touch shared store so SwiftUI tracks dialog list changes.
        .onChange(of: store.dialogs.count) { _, _ in dialogsRevision &+= 1 }
        .onChange(of: store.selectedDialogID) { _, _ in dialogsRevision &+= 1 }
        .onAppear {
            ensureDialogForTreeContext()
            applyHelperSeedIfNeeded()
        }
        .onChange(of: appState.bonsaiContextTreeID) { _, _ in
            ensureDialogForTreeContext()
        }
        .onChange(of: appState.bonsaiContextGeneration) { _, _ in
            ensureDialogForTreeContext()
        }
        .alert("Could not save to Images", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
    }

    private var dialogsColumn: some View {
        let _ = dialogsRevision
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("BonsAI dialogs")
                    .font(FaloTypography.cardRowTitle)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Spacer(minLength: 0)
                Button {
                    _ = store.createDialog(treeID: appState.bonsaiContextTreeID)
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .buttonStyle(.borderless)
                .help("New dialog")
                .accessibilityLabel("New dialog")
            }
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.small)

            Divider().opacity(0.35)

            if store.dialogs.isEmpty {
                ContentUnavailableView(
                    "No dialogs yet",
                    systemImage: "bubble.left.and.bubble.right",
                    description: Text("Start a new dialog to ask BonsAI.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(selection: Binding(
                    get: { store.selectedDialogID },
                    set: { store.select($0) }
                )) {
                    ForEach(store.dialogs) { dialog in
                        dialogRow(dialog)
                            .tag(dialog.id)
                    }
                }
                .contextMenu(forSelectionType: UUID.self) { ids in
                    Button("Delete", role: .destructive) {
                        for id in ids {
                            store.deleteDialog(id: id)
                        }
                    }
                }
                .listStyle(.sidebar)
                .faloScrollSurface()
                .scrollContentBackground(.hidden)
            }
        }
        .background(BonsaiWorldColors.canvas)
    }

    private func dialogRow(_ dialog: BonsAIDialog) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            HStack(spacing: FaloSpacing.xSmall) {
                Text(dialog.title)
                    .font(FaloTypography.cardRowTitle)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                if dialog.wantsLibrarySync {
                    Image(systemName: "iphone.and.arrow.forward")
                        .font(.caption2)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                        .help("Keep on both devices")
                }
            }
            Text(dialog.previewLine)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .lineLimit(2)
            Text(dialog.updatedAt.formatted(date: .abbreviated, time: .shortened))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    @ViewBuilder
    private var detailColumn: some View {
        if let dialog = store.selectedDialog {
            BonsAIChatView(
                context: context(for: dialog),
                dialogID: dialog.id,
                store: store,
                libraryTreeID: dialog.treeID ?? appState.bonsaiContextTreeID,
                onOpenAddOn: { appState.openBonsAIAddOn() },
                onSaveImageToLibrary: { jpeg in
                    Task { await saveToImages(jpeg) }
                },
                keepOnBothDevices: Binding(
                    get: {
                        store.dialogs.first(where: { $0.id == dialog.id })?.wantsLibrarySync ?? false
                    },
                    set: { store.setWantsLibrarySync($0, for: dialog.id) }
                ),
                compose: compose
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BonsaiWorldColors.canvas)
            .id(dialog.id)
            .onChange(of: dialog.id) { _, _ in
                compose = BonsAIComposeSession()
            }
        } else {
            ContentUnavailableView(
                "Select a dialog",
                systemImage: "bubble.left",
                description: Text("Choose a dialog on the left, or start a new one.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BonsaiWorldColors.canvas)
        }
    }

    private func applyHelperSeedIfNeeded() {
        guard let seed = BonsAIHelperSeed.take() else { return }
        if store.selectedDialogID == nil {
            _ = store.createDialog(treeID: appState.bonsaiContextTreeID)
        }
        compose.draft = seed
    }

    private func ensureDialogForTreeContext() {
        if store.dialogs.isEmpty {
            _ = store.createDialog(treeID: appState.bonsaiContextTreeID)
            return
        }
        if store.selectedDialogID == nil {
            store.select(store.dialogs.first?.id)
        }
        if let treeID = appState.bonsaiContextTreeID,
           let selected = store.selectedDialog,
           selected.treeID != treeID {
            if let match = store.dialogs.first(where: { $0.treeID == treeID }) {
                store.select(match.id)
            } else {
                _ = store.createDialog(treeID: treeID)
            }
        }
    }

    private func context(for dialog: BonsAIDialog) -> BonsAIContext {
        let treeID = dialog.treeID ?? appState.bonsaiContextTreeID
        guard let treeID, let tree = treeService.getTree(id: treeID) else {
            return BonsAIContext(tree: nil, gardenSensors: gardenSensorsBlock)
        }
        let healthCause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        let health = healthCause.isEmpty
            ? tree.healthStatus.title
            : "\(tree.healthStatus.title). \(healthCause)"
        let profile = BonsAIKnowledgeSupport.resolveProfile(
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID,
            botanicalName: tree.botanicalName
        )
        return BonsAIContext(tree: BonsAITreeContext(
            name: BonsAIContextText.displayName(
                nickname: tree.nickname,
                bonsaiName: tree.bonsaiName,
                botanicalName: tree.botanicalName
            ),
            species: BonsAIContextText.recorded(tree.botanicalName),
            age: BonsAIContextText.age(years: tree.ageInWholeYears()),
            size: BonsAIContextText.size(
                sizeClass: tree.sizeClassID.flatMap { referenceData.sizeClass(id: $0)?.name },
                heightMillimetres: tree.heightMillimetres,
                crownWidthMillimetres: tree.crownWidthMillimetres,
                nebariWidthMillimetres: tree.nebariWidthMillimetres,
                trunkDiameterMillimetres: tree.trunkDiameterMillimetres
            ),
            health: health,
            placement: BonsAIContextText.placement(
                strategy: tree.placementStrategy,
                season: tree.seasonPlacement
            ),
            location: BonsAIContextText.recorded(
                referenceData.location(id: tree.locationID)?.name ?? ""
            ),
            lastRepot: BonsAIContextText.lastRepot(date: tree.lastRepottedDate),
            history: history(for: tree),
            workLog: workLog(for: tree.id),
            speciesKnowledge: profile.map(BonsAIKnowledgeSupport.speciesDigest(for:)) ?? "",
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID
        ), gardenSensors: gardenSensorsBlock)
    }

    private var gardenSensorsBlock: String {
        BonsAIGardenSensorContext.promptBlock(
            telldus: telldusService,
            rainPoint: rainPointService,
            locationName: { referenceData.location(id: $0)?.name }
        )
    }

    private func history(for tree: Tree) -> String {
        var parts: [String] = []
        let known = tree.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
        if !known.isEmpty { parts.append(known) }
        let notes = tree.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty { parts.append(notes) }
        let journal = journalService.history(for: tree.id).prefix(8).map { entry in
            let date = entry.recordedAt.formatted(date: .abbreviated, time: .omitted)
            return "\(date): \(entry.text)"
        }
        parts.append(contentsOf: journal)
        return parts.joined(separator: "\n")
    }

    private func workLog(for treeID: UUID) -> String {
        workService.history(for: treeID).prefix(12).map { record in
            let name = workService.workType(id: record.workTypeID)?.name
                ?? CanonicalWorkTypeID.name(for: record.workTypeID)
            let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
            let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if notes.isEmpty { return "\(date) — \(name)" }
            return "\(date) — \(name): \(notes)"
        }
        .joined(separator: "\n")
    }

    private func saveToImages(_ jpeg: Data) async {
        do {
            _ = try await imageImportService.importImage(
                data: jpeg,
                fileExtension: "jpg",
                fileName: "BonsAI \(Date.now.formatted(date: .numeric, time: .shortened)).jpg",
                asPrimary: false
            )
            await MainActor.run {
                appState.selectSection(.mediaImages)
            }
        } catch {
            await MainActor.run {
                saveError = error.localizedDescription
            }
        }
    }
}
