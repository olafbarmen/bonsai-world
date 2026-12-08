//
//  SeedBatchProfileView.swift
//  Bonsai World
//
//  Seed Batch profile — Mac SeedBatchDetailView fields and work actions the model supports.
//

import PhotosUI
import SwiftUI
import UIKit

struct SeedBatchProfileView: View {
    @Environment(DemoLibrary.self) private var library

    let batchID: UUID

    @State private var name: String = ""
    @State private var species: String = ""
    @State private var nickname: String = ""
    @State private var stage: SeedBatchStage = .planned
    @State private var notes: String = ""
    @State private var soilMixID: UUID?
    @State private var source: String = ""
    @State private var seedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var locationID: UUID?
    @State private var containerDescription: String = ""
    @State private var initialSeedCountText = ""
    @State private var viableSeedCountText = ""
    @State private var sownCountText = ""
    @State private var germCountText = ""
    @State private var survivingCountText = ""
    @State private var selectCountText = ""
    @State private var didLoad = false
    @State private var confirmAdvance = false
    @State private var confirmFailed = false
    @State private var showSow = false
    @State private var showGerm = false
    @State private var showSurvive = false
    @State private var showSeparate = false
    @State private var showStartStrat = false
    @State private var stratificationNotes = ""
    @State private var stratificationSoilMixID: UUID?
    @State private var isShowingAddPhotoOptions = false
    @State private var isPhotoPickerPresented = false
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var isShowingCamera = false
    @State private var photoPendingRemoval: UUID?
    @State private var confirmRemovePhoto = false

    private var batch: SeedBatch? { library.seedBatch(id: batchID) }

    private var editableStages: [SeedBatchStage] {
        SeedBatchStage.allCases.filter(\.isActive)
    }

    private var nextStage: SeedBatchStage? {
        batch?.stage.nextActiveStage
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Group {
            if let batch {
                formContent(batch)
            } else {
                ContentUnavailableView("Seed Batch not found", systemImage: "leaf.arrow.circlepath")
            }
        }
        .onAppear { loadIfNeeded() }
        .confirmationDialog(
            "Advance to \(nextStage?.title ?? "next stage")?",
            isPresented: $confirmAdvance,
            titleVisibility: .visible
        ) {
            Button("Advance") {
                if let advanced = library.advanceSeedBatchStage(id: batchID) {
                    stage = advanced
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(
            "Mark this batch failed?",
            isPresented: $confirmFailed,
            titleVisibility: .visible
        ) {
            Button("Mark Failed", role: .destructive) {
                _ = library.markSeedBatchFailed(id: batchID)
                stage = .failed
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(
            "Remove this photo?",
            isPresented: $confirmRemovePhoto,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                if let imageID = photoPendingRemoval {
                    library.removePhoto(fromSeedBatch: batchID, imageID: imageID)
                }
                photoPendingRemoval = nil
            }
            Button("Cancel", role: .cancel) {
                photoPendingRemoval = nil
            }
        }
        .confirmationDialog("Add Photo", isPresented: $isShowingAddPhotoOptions, titleVisibility: .visible) {
            if MobilePhotoImport.isCameraAvailable {
                Button("Take Photo") { isShowingCamera = true }
            }
            Button("Choose from Photos") { isPhotoPickerPresented = true }
            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $isPhotoPickerPresented, selection: $photoPickerItem, matching: .images)
        .onChange(of: photoPickerItem) { _, newItem in
            guard let newItem else { return }
            Task { await importPickedItem(newItem) }
        }
        .fullScreenCover(isPresented: $isShowingCamera) {
            MobileCameraPicker(
                onImage: { image in
                    isShowingCamera = false
                    importCameraImage(image)
                },
                onCancel: { isShowingCamera = false }
            )
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showSow) { sowSheet }
        .sheet(isPresented: $showGerm) { germSheet }
        .sheet(isPresented: $showSurvive) { surviveSheet }
        .sheet(isPresented: $showSeparate) { separateSheet }
        .sheet(isPresented: $showStartStrat) {
            if let batch {
                startStratSheet(batch)
            }
        }
    }

    private func formContent(_ batch: SeedBatch) -> some View {
        Form {
            // A2 — three zones: Your batch → Next → Knowledge (catalog behind one door).
            yourBatchSection(batch)
            nextSection(batch)
            if let profile = library.stratificationProfile(for: batch) {
                knowledgeSection(profile)
            }
            if showsPropagationResults(for: batch.stage) {
                resultsSection(batch)
            }
            soilMixSection
            moreActionsSection(batch)
            timelineSection(batch)
            photosSection(batch)
            notesSection
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(seedNavigationTitle(batch))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") { save() }
                    .font(FaloTypography.caption)
                    .disabled(!canSave)
            }
        }
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
    }

    /// Counts that matter for this stage — avoids a wall of zeros while stratifying.
    private func showsCount(_ key: BatchCountKey, for stage: SeedBatchStage) -> Bool {
        switch key {
        case .viable:
            return true
        case .sown, .germinated:
            switch stage {
            case .sown, .germinating, .seedling, .developing, .completed, .failed:
                return true
            default:
                return false
            }
        case .surviving, .selected, .treesCreated:
            switch stage {
            case .seedling, .developing, .completed, .failed:
                return true
            default:
                return false
            }
        }
    }

    private enum BatchCountKey {
        case viable, sown, germinated, surviving, selected, treesCreated
    }

    private func showsPropagationResults(for stage: SeedBatchStage) -> Bool {
        switch stage {
        case .sown, .germinating, .seedling, .developing, .completed, .failed:
            return true
        default:
            return false
        }
    }

    @ViewBuilder
    private func yourBatchSection(_ batch: SeedBatch) -> some View {
        Section {
            heroSection(batch)

            if !batch.batchCode.isEmpty {
                LabeledContent("Batch code", value: batch.batchCode)
            }
            LabeledContent("Botanical Name") {
                TextField("Botanical Name", text: $name)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Botanical Name")
            }
            LabeledContent("Common Name") {
                TextField("Common Name", text: $species)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Common Name")
            }
            LabeledContent("Nickname") {
                TextField("Nickname", text: $nickname)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Nickname")
            }
            LabeledContent("Source") {
                TextField("Source", text: $source)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Source")
            }
            LabeledContent("Seed year") {
                TextField("Seed year", value: $seedYear, format: .number.grouping(.never))
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Seed year")
            }
            LabeledContent("Number of seeds") {
                TextField("Number of seeds", text: $initialSeedCountText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Number of seeds")
            }

            Picker("Stage", selection: $stage) {
                ForEach(editableStages) { value in
                    Text(value.title).tag(value)
                }
            }
            Picker("Location", selection: $locationID) {
                Text("None").tag(Optional<UUID>.none)
                ForEach(library.orderedLocations) { location in
                    Text(location.name).tag(Optional(location.id))
                }
            }
            LabeledContent("Container") {
                TextField("Container", text: $containerDescription)
                    .multilineTextAlignment(.trailing)
                    .labelsHidden()
                    .accessibilityLabel("Container")
            }

            if batch.stage == .stratifying, let phase = batch.currentPhase {
                LabeledContent("Phase", value: phase.phaseType.title)
                if let temp = phase.temperatureLabel {
                    LabeledContent("Temperature", value: temp)
                }
                if let advised = phase.recommendedDurationLabel {
                    LabeledContent("Advised time", value: advised)
                }
                if let start = phase.startedAt, let days = phase.selectedDurationDays {
                    let elapsed = Calendar.current.dateComponents([.day], from: start, to: .now).day ?? 0
                    LabeledContent("Progress", value: "Day \(max(elapsed, 0)) / \(days)")
                }
            }

            if showsCount(.viable, for: batch.stage) {
                LabeledContent("Viable") {
                    TextField("Viable", text: $viableSeedCountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .labelsHidden()
                        .accessibilityLabel("Viable")
                }
            }
            if showsCount(.sown, for: batch.stage) {
                LabeledContent("Sown") {
                    TextField("Sown", text: $sownCountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .labelsHidden()
                        .accessibilityLabel("Sown")
                }
            }
            if showsCount(.germinated, for: batch.stage) {
                LabeledContent("Germinated") {
                    TextField("Germinated", text: $germCountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .labelsHidden()
                        .accessibilityLabel("Germinated")
                }
            }
            if showsCount(.surviving, for: batch.stage) {
                LabeledContent("Surviving") {
                    TextField("Surviving", text: $survivingCountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .labelsHidden()
                        .accessibilityLabel("Surviving")
                }
            }
            if showsCount(.selected, for: batch.stage) {
                LabeledContent("Selected", value: "\(batch.selectedTreeCount)")
            }
            if showsCount(.treesCreated, for: batch.stage) {
                LabeledContent("Trees created", value: "\(batch.createdTreeIDs.count)")
            }
        } header: {
            Text("Your batch")
        }
    }

    @ViewBuilder
    private func nextSection(_ batch: SeedBatch) -> some View {
        Section {
            if batch.stage == .planned {
                Button("Start Stratification") {
                    stratificationNotes = ""
                    stratificationSoilMixID = soilMixID
                    showStartStrat = true
                }
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.accent)
                Button("Skip to Ready to Sow") {
                    if let updated = library.skipSeedBatchToReadyToSow(id: batchID) {
                        stage = updated.stage
                    }
                }
                .font(FaloTypography.caption)
            } else if batch.stage == .stratifying {
                Button("Complete Current Phase") {
                    if let updated = library.completeSeedBatchTreatmentPhase(id: batchID) {
                        stage = updated.stage
                    }
                }
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.accent)
                Button("Record Sowing") { showSow = true }
                    .font(FaloTypography.caption)
            } else if batch.stage == .readyToSow {
                Button("Record Sowing") { showSow = true }
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
            } else if batch.stage == .sown || batch.stage == .germinating {
                Button("Record Germination") { showGerm = true }
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
            } else if batch.stage == .seedling || batch.stage == .developing {
                Button("Update Survival") { showSurvive = true }
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                Button("Separate Seedlings") { showSeparate = true }
                    .font(FaloTypography.caption)
            }

            if nextStage != nil, batch.stage != .planned, batch.stage != .stratifying {
                Button("Advance Stage") { confirmAdvance = true }
                    .font(FaloTypography.caption)
            }
        } header: {
            Text("Next")
        } footer: {
            if batch.stage == .planned {
                Text("Start Stratification uses the catalog process for this species.")
            } else if let nextStage, batch.stage != .stratifying {
                Text("Next stage: \(nextStage.title)")
            }
        }
    }

    @ViewBuilder
    private func knowledgeSection(_ profile: SpeciesStratificationProfile) -> some View {
        Section {
            if !profile.bonsaiRelevance.isEmpty {
                Text(profile.bonsaiRelevance)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            LabeledContent("Treatment", value: profile.treatmentType.title)
            if let cold = profile.coldStep, let days = cold.durationLabel {
                LabeledContent("Cold stratification", value: days)
            }
            LabeledContent("Confidence", value: profile.confidenceLevel.title)

            DisclosureGroup("Species guidance") {
                MobileSeedProcessSection(profile: profile, showsHeader: false)
                MobileSeedSpeciesDetails(profile: profile, embedsDisclosuresOnly: true)
            }
            .font(FaloTypography.caption.weight(.semibold))
        } header: {
            Text("Knowledge")
        } footer: {
            Text("Catalog from Seed Stratification — not your batch notes.")
        }
    }

    @ViewBuilder
    private func moreActionsSection(_ batch: SeedBatch) -> some View {
        if batch.stage.isActive {
            Section {
                Button("Mark Failed", role: .destructive) {
                    confirmFailed = true
                }
                .font(FaloTypography.caption)
            }
        }
    }

    private func heroSection(_ batch: SeedBatch) -> some View {
        let imageID = batch.primaryImageID ?? batch.imageIDs.last
        return HStack(alignment: .top, spacing: FaloSpacing.medium) {
                Group {
                    if let imageID {
                        MobileAssetImage(imageID: imageID)
                    } else {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(BonsaiWorldColors.canvas)
                    }
                }
                .frame(width: 112, height: 140)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(batch.displayTitle)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if !batch.batchCode.isEmpty {
                        Text(batch.batchCode)
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    Text("\(batch.initialSeedCount) seeds · \(batch.stage.title)")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Button("Add Photo") { isShowingAddPhotoOptions = true }
                        .font(FaloTypography.caption)
                        .accessibilityLabel("Add Photo")
                    if imageID != nil {
                        Button("Remove Photo", role: .destructive) {
                            photoPendingRemoval = imageID
                            confirmRemovePhoto = true
                        }
                        .font(FaloTypography.caption)
                        .accessibilityLabel("Remove Photo")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, FaloSpacing.small)
            .listRowBackground(BonsaiWorldColors.raisedSurface)
    }

    private func resultsSection(_ batch: SeedBatch) -> some View {
        Section("Propagation Results") {
            LabeledContent("Germination", value: SeedBatch.percentLabel(batch.germinationRate))
            LabeledContent("Seedling survival", value: SeedBatch.percentLabel(batch.survivalRate))
            LabeledContent("Seed → seedling", value: SeedBatch.percentLabel(batch.seedToSeedlingRate))
            LabeledContent("Seed → tree", value: SeedBatch.percentLabel(batch.seedToTreeRate))
        }
    }

    @ViewBuilder
    private var soilMixSection: some View {
        if !library.orderedSoilMixes.isEmpty {
            Section("Soil Mix") {
                Picker("Soil Mix", selection: $soilMixID) {
                    Text("None").tag(Optional<UUID>.none)
                    ForEach(library.orderedSoilMixes) { mix in
                        Text(mix.name).tag(Optional(mix.id))
                    }
                }
                .accessibilityLabel("Soil Mix")

                if let mixID = soilMixID,
                   let mixName = library.soilMix(id: mixID)?.name.trimmingCharacters(in: .whitespacesAndNewlines),
                   !mixName.isEmpty
                {
                    NavigationLink(value: MobileRoute.soilMix(mixID)) {
                        Text(mixName)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .accessibilityLabel("Open \(mixName)")
                    .accessibilityHint("Open soil mix")
                }
            }
        }
    }

    private func startStratSheet(_ batch: SeedBatch) -> some View {
        let seedMixes = library.orderedSoilMixes.filter { $0.contextTags.contains(.seeds) }
        let profile = library.stratificationProfile(for: batch)
        return NavigationStack {
            Form {
                Section("Medium") {
                    if seedMixes.isEmpty {
                        Text("Optional. Describe paper towel, box, or other methods under Notes.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    } else {
                        Picker("Soil mix", selection: $stratificationSoilMixID) {
                            Text("None").tag(Optional<UUID>.none)
                            ForEach(seedMixes) { mix in
                                Text(mix.name).tag(Optional(mix.id))
                            }
                        }
                    }
                    TextField("How you stratify (optional)", text: $stratificationNotes, axis: .vertical)
                        .lineLimit(2...5)
                }
                if let profile {
                    Section("Catalog process") {
                        Text(profile.treatmentType.title)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        ForEach(profile.treatmentPhasesForStart) { step in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(step.type.title)
                                if let days = step.durationLabel {
                                    Text("Advised: \(days)")
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                                if let temp = step.temperatureLabel {
                                    Text(temp)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Start Stratification")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showStartStrat = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        let mixName = stratificationSoilMixID.flatMap { id in
                            seedMixes.first(where: { $0.id == id })?.name
                        } ?? ""
                        if let updated = library.startSeedBatchStratification(
                            id: batchID,
                            mediumDescription: mixName,
                            locationID: locationID ?? batch.locationID,
                            soilMixID: stratificationSoilMixID,
                            notes: stratificationNotes
                        ) {
                            stage = updated.stage
                            soilMixID = updated.soilMixID
                            showStartStrat = false
                        }
                    }
                    .disabled(profile == nil)
                }
            }
        }
    }

    @ViewBuilder
    private func timelineSection(_ batch: SeedBatch) -> some View {
        if !batch.orderedEvents.isEmpty {
            Section("Timeline") {
                ForEach(Array(batch.orderedEvents.reversed().prefix(20))) { event in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        Text(event.date.formatted(date: .abbreviated, time: .shortened))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Text(event.kind.title)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        if let quantity = event.quantity {
                            Text("Quantity: \(quantity)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                        if !event.notes.isEmpty {
                            Text(event.notes)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextEditor(text: $notes)
                .frame(minHeight: 88)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .accessibilityLabel("Notes")
        }
    }

    private var sowSheet: some View {
        NavigationStack {
            Form {
                Section("Sowing") {
                    TextField("Seeds sown", text: $sownCountText)
                        .keyboardType(.numberPad)
                    Picker("Soil mix", selection: $soilMixID) {
                        Text("Select").tag(Optional<UUID>.none)
                        ForEach(library.orderedSoilMixes) { mix in
                            Text(mix.name).tag(Optional(mix.id))
                        }
                    }
                    TextField("Container", text: $containerDescription)
                    Picker("Location", selection: $locationID) {
                        Text("Keep current").tag(Optional<UUID>.none)
                        ForEach(library.orderedLocations) { location in
                            Text(location.name).tag(Optional(location.id))
                        }
                    }
                }
            }
            .navigationTitle("Record Sowing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showSow = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let count = Int(sownCountText), count > 0 else { return }
                        if library.recordSeedBatchSowing(
                            id: batchID,
                            sownCount: count,
                            soilMixID: soilMixID,
                            locationID: locationID,
                            containerDescription: containerDescription
                        ) {
                            stage = library.seedBatch(id: batchID)?.stage ?? stage
                            showSow = false
                        }
                    }
                }
            }
        }
    }

    private var germSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Germinated count", text: $germCountText)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("Record Germination")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showGerm = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let count = Int(germCountText), count >= 0 else { return }
                        if library.recordSeedBatchGermination(id: batchID, germinatedCount: count) {
                            stage = library.seedBatch(id: batchID)?.stage ?? stage
                            showGerm = false
                        }
                    }
                }
            }
        }
    }

    private var surviveSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Surviving seedlings", text: $survivingCountText)
                        .keyboardType(.numberPad)
                }
            }
            .navigationTitle("Update Survival")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showSurvive = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let count = Int(survivingCountText), count >= 0 else { return }
                        if library.updateSeedBatchSurvival(id: batchID, survivingCount: count) {
                            stage = library.seedBatch(id: batchID)?.stage ?? stage
                            showSurvive = false
                        }
                    }
                }
            }
        }
    }

    private var separateSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Seedlings to select", text: $selectCountText)
                        .keyboardType(.numberPad)
                } footer: {
                    if let batch {
                        Text("Surviving: \(batch.survivingSeedlingCount)")
                    }
                }
            }
            .navigationTitle("Separate Seedlings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showSeparate = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let count = Int(selectCountText), count > 0 else { return }
                        if library.separateSeedBatchSeedlings(id: batchID, selectCount: count) {
                            stage = library.seedBatch(id: batchID)?.stage ?? stage
                            survivingCountText = "\(library.seedBatch(id: batchID)?.survivingSeedlingCount ?? 0)"
                            showSeparate = false
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func photosSection(_ batch: SeedBatch) -> some View {
        Section("Photos") {
            if batch.imageIDs.isEmpty {
                Text("No photos yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(batch.imageIDs, id: \.self) { imageID in
                            Button {
                                library.setPrimaryImage(seedBatchID: batch.id, imageID: imageID)
                            } label: {
                                ZStack(alignment: .bottomLeading) {
                                    MobileAssetImage(imageID: imageID)
                                    if batch.primaryImageID == imageID {
                                        Text("Primary")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                                            .padding(.horizontal, FaloSpacing.xSmall)
                                            .padding(.vertical, 2)
                                            .background(BonsaiWorldColors.surface.opacity(0.92))
                                            .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                                            .padding(FaloSpacing.xSmall)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Set as Primary") {
                                    library.setPrimaryImage(seedBatchID: batch.id, imageID: imageID)
                                }
                                Button("Remove Photo", role: .destructive) {
                                    photoPendingRemoval = imageID
                                    confirmRemovePhoto = true
                                }
                            }
                            .accessibilityLabel(batch.primaryImageID == imageID ? "Primary photo" : "Set as primary photo")
                            .accessibilityHint("Long press for more options")
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }

            Button("Add Photo") {
                isShowingAddPhotoOptions = true
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .listRowBackground(BonsaiWorldColors.surface)
            .accessibilityLabel("Add Photo")
            .accessibilityHint("Take a photo or choose from Photos")

            if !batch.imageIDs.isEmpty {
                Text("Long press a photo to remove it.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .listRowBackground(BonsaiWorldColors.surface)
            }
        }
    }

    private func loadIfNeeded() {
        guard !didLoad, let batch else { return }
        name = batch.botanicalName
        species = batch.commonName
        nickname = batch.nickname
        stage = batch.stage.isActive ? batch.stage : .planned
        notes = batch.notes
        soilMixID = batch.soilMixID
        source = batch.source
        seedYear = batch.seedYear
        locationID = batch.locationID
        containerDescription = batch.containerDescription
        initialSeedCountText = "\(batch.initialSeedCount)"
        viableSeedCountText = "\(batch.viableSeedCount)"
        sownCountText = "\(batch.sownSeedCount)"
        germCountText = "\(batch.germinatedSeedCount)"
        survivingCountText = "\(batch.survivingSeedlingCount)"
        didLoad = true
    }

    private func seedNavigationTitle(_ batch: SeedBatch) -> String {
        let code = batch.batchCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let stageTitle = stage.title
        if code.isEmpty { return stageTitle }
        return "\(code) · \(stageTitle)"
    }

    private func save() {
        library.updateSeedBatch(
            id: batchID,
            name: name,
            species: species,
            nickname: nickname,
            stage: stage,
            notes: notes,
            soilMixID: soilMixID,
            source: source,
            seedYear: seedYear,
            containerDescription: containerDescription,
            initialSeedCount: Int(initialSeedCountText),
            viableSeedCount: Int(viableSeedCountText),
            sownSeedCount: Int(sownCountText),
            germinatedSeedCount: Int(germCountText),
            survivingSeedlingCount: Int(survivingCountText)
        )
        library.setSeedBatchLocation(id: batchID, locationID: locationID)
    }

    private func importPickedItem(_ item: PhotosPickerItem) async {
        photoPickerItem = nil
        guard let jpeg = await MobilePhotoImport.jpeg(from: item) else { return }
        _ = library.addPhoto(
            toSeedBatch: batchID,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName
        )
    }

    private func importCameraImage(_ image: UIImage) {
        guard let jpeg = MobilePhotoImport.jpeg(from: image, fileName: "camera.jpg") else { return }
        _ = library.addPhoto(
            toSeedBatch: batchID,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName
        )
    }
}

#Preview {
    NavigationStack {
        SeedBatchProfileView(batchID: UUID())
    }
    .environment(DemoLibrary.preview)
}
