//
//  BonsAIMobileHost.swift
//  Bonsai World
//
//  Knowledge → BonsAI. Dialog list + conversation (same idea as Mac).
//  Dialog opens in a sheet so DemoLibrary sync cannot remount the TextField
//  and wipe typing after one character (same class of bug as Edit Collection).
//

import SwiftUI
import UIKit

private struct BonsAIMobileOpenDialog: Identifiable {
    let id: UUID
    let title: String
    let context: BonsAIContext
    /// Owned here so remounts of the sheet cannot wipe Ask typing.
    let compose: BonsAIComposeSession
}

struct BonsAIMobileHost: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    var treeID: UUID?

    @Bindable private var store = BonsAIDialogStore.shared
    @State private var showAddOn = false
    @State private var saveError: String?
    @State private var openDialog: BonsAIMobileOpenDialog?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if store.dialogs.isEmpty {
                    ContentUnavailableView(
                        "No dialogs yet",
                        systemImage: "bubble.left.and.bubble.right",
                        description: Text("Start a new dialog to ask BonsAI.")
                    )
                } else {
                    List {
                        Section("BonsAI dialogs") {
                            ForEach(store.dialogs) { dialog in
                                Button {
                                    openDialog = BonsAIMobileOpenDialog(
                                        id: dialog.id,
                                        title: dialog.title,
                                        context: context(for: dialog),
                                        compose: BonsAIComposeSession()
                                    )
                                } label: {
                                    dialogRow(dialog)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .listRowBackground(BonsaiWorldColors.surface)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button("Delete", role: .destructive) {
                                        store.deleteDialog(id: dialog.id)
                                    }
                                }
                            }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(BonsaiWorldColors.canvas)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("BonsAI")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    let dialog = store.createDialog(treeID: treeID)
                    openDialog = BonsAIMobileOpenDialog(
                        id: dialog.id,
                        title: dialog.title,
                        context: context(for: dialog),
                        compose: BonsAIComposeSession()
                    )
                } label: {
                    Image(systemName: "square.and.pencil")
                }
                .accessibilityLabel("New dialog")
            }
        }
        .sheet(item: $openDialog) { item in
            BonsAIMobileDialogSheet(
                store: store,
                dialogID: item.id,
                title: item.title,
                context: item.context,
                libraryTreeID: store.dialogs.first(where: { $0.id == item.id })?.treeID ?? treeID,
                compose: item.compose,
                onOpenAddOn: { showAddOn = true },
                onSaveImageToLibrary: { jpeg in saveToImages(jpeg) }
            )
        }
        .onAppear {
            guard ProcessInfo.processInfo.arguments.contains("-BonsaiAskTypingProbe") else { return }
            guard openDialog == nil else { return }
            let dialog = store.dialogs.first ?? store.createDialog(treeID: treeID)
            openDialog = BonsAIMobileOpenDialog(
                id: dialog.id,
                title: dialog.title,
                context: context(for: dialog),
                compose: BonsAIComposeSession()
            )
        }
        .sheet(isPresented: $showAddOn) {
            NavigationStack {
                MobileBonsAIAddOnSettingsView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Done") { showAddOn = false }
                        }
                    }
            }
        }
        .alert("Could not save to Images", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) { saveError = nil }
        } message: {
            Text(saveError ?? "")
        }
        .onAppear {
            ensureDialogForTreeContext()
            openHelperSeededDialogIfNeeded()
        }
        .onChange(of: treeID) { _, _ in
            ensureDialogForTreeContext()
        }
    }

    /// Title-bar helper left a question — open a dialog with it in the Ask field.
    private func openHelperSeededDialogIfNeeded() {
        guard let seed = BonsAIHelperSeed.take() else { return }
        guard openDialog == nil else { return }
        let dialog = store.dialogs.first ?? store.createDialog(treeID: treeID)
        var compose = BonsAIComposeSession()
        compose.draft = seed
        openDialog = BonsAIMobileOpenDialog(
            id: dialog.id,
            title: dialog.title,
            context: context(for: dialog),
            compose: compose
        )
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

    private func ensureDialogForTreeContext() {
        if store.dialogs.isEmpty {
            _ = store.createDialog(treeID: treeID)
            return
        }
        if store.selectedDialogID == nil {
            store.select(store.dialogs.first?.id)
        }
        if let treeID,
           let selected = store.selectedDialog,
           selected.treeID != treeID {
            if let match = store.dialogs.first(where: { $0.treeID == treeID }) {
                store.select(match.id)
            } else {
                _ = store.createDialog(treeID: treeID)
            }
        }
    }

    private func saveToImages(_ jpeg: Data) {
        let size: (width: Int, height: Int) = {
            if let image = UIImage(data: jpeg), let cg = image.cgImage {
                return (cg.width, cg.height)
            }
            return (0, 0)
        }()
        let name = "BonsAI \(Date.now.formatted(date: .numeric, time: .shortened)).jpg"
        guard library.addCatalogPhoto(
            jpegData: jpeg,
            width: size.width,
            height: size.height,
            fileName: name
        ) != nil else {
            saveError = "Could not write the photo into Images."
            return
        }
        appendMobileRoute(.images)
    }

    private func context(for dialog: BonsAIDialog) -> BonsAIContext {
        let resolvedTreeID = dialog.treeID ?? treeID
        guard let resolvedTreeID, let tree = library.tree(id: resolvedTreeID) else {
            return BonsAIContext(tree: nil, gardenSensors: gardenSensorsBlock)
        }
        let healthCause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        let health = healthCause.isEmpty
            ? tree.healthStatus.title
            : "\(tree.healthStatus.title). \(healthCause)"
        let known = tree.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = tree.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let history = [known, notes].filter { !$0.isEmpty }.joined(separator: "\n")
        let profile = BonsAIKnowledgeSupport.resolveProfile(
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID,
            botanicalName: tree.botanicalName
        )
        return BonsAIContext(tree: BonsAITreeContext(
            name: MobileTreePresentation.title(for: tree),
            species: BonsAIContextText.recorded(tree.botanicalName),
            age: BonsAIContextText.age(years: tree.ageInWholeYears()),
            size: BonsAIContextText.size(
                sizeClass: tree.sizeClassID.flatMap { id in
                    library.orderedSizeClasses.first { $0.id == id }?.name
                },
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
            location: BonsAIContextText.recorded(library.locationName(for: tree.locationID) ?? ""),
            lastRepot: BonsAIContextText.lastRepot(date: tree.lastRepottedDate),
            history: history,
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
            locationName: { library.locationName(for: $0) }
        )
    }

    private func workLog(for treeID: UUID) -> String {
        library.work(for: treeID).prefix(12).map { record in
            let name = library.orderedWorkTypes.first { $0.id == record.workTypeID }?.name
                ?? CanonicalWorkTypeID.name(for: record.workTypeID)
            let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
            let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if notes.isEmpty { return "\(date) — \(name)" }
            return "\(date) — \(name): \(notes)"
        }
        .joined(separator: "\n")
    }
}

/// Sheet body does not read DemoLibrary in `body`, so sync cannot wipe the Ask field.
private struct BonsAIMobileDialogSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @Bindable var store: BonsAIDialogStore
    let dialogID: UUID
    let title: String
    let context: BonsAIContext
    var libraryTreeID: UUID?
    /// Held as @State so sheet remounts keep the same class instance.
    @State private var compose: BonsAIComposeSession
    var onOpenAddOn: () -> Void
    var onSaveImageToLibrary: (Data) -> Void

    init(
        store: BonsAIDialogStore,
        dialogID: UUID,
        title: String,
        context: BonsAIContext,
        libraryTreeID: UUID? = nil,
        compose: BonsAIComposeSession,
        onOpenAddOn: @escaping () -> Void,
        onSaveImageToLibrary: @escaping (Data) -> Void
    ) {
        self.store = store
        self.dialogID = dialogID
        self.title = title
        self.context = context
        self.libraryTreeID = libraryTreeID
        _compose = State(initialValue: compose)
        self.onOpenAddOn = onOpenAddOn
        self.onSaveImageToLibrary = onSaveImageToLibrary
    }

    var body: some View {
        NavigationStack {
            BonsAIChatView(
                context: context,
                dialogID: dialogID,
                store: store,
                libraryTreeID: libraryTreeID,
                onOpenAddOn: onOpenAddOn,
                onSaveImageToLibrary: onSaveImageToLibrary,
                keepOnBothDevices: Binding(
                    get: {
                        store.dialogs.first(where: { $0.id == dialogID })?.wantsLibrarySync ?? false
                    },
                    set: { store.setWantsLibrarySync($0, for: dialogID) }
                ),
                compose: compose
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onAppear { library.beginFormEditing() }
        .onDisappear { library.endFormEditing() }
    }
}
