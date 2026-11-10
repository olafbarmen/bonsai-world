//
//  NurseryPropagationProfileView.swift
//  Bonsai World
//
//  Field Cutting / Air Layer detail — Mac NurseryPropagationDetailView fields.
//

import SwiftUI

struct NurseryPropagationProfileView: View {
    @Environment(DemoLibrary.self) private var library

    let projectID: UUID

    @State private var botanicalName = ""
    @State private var commonName = ""
    @State private var quantityText = "1"
    @State private var parentTreeID: UUID?
    @State private var locationID: UUID?
    @State private var notes = ""
    @State private var stage: NurseryPropagationStage = .planned
    @State private var airLayerSeparated = false
    @State private var airLayerSeparationDate = Date()
    @State private var airLayerSeparationNotes = ""
    @State private var confirmFail = false
    @State private var confirmAdvance = false
    @State private var isShowingTransfer = false

    private var project: NurseryPropagationProject? {
        library.nurseryPropagationProject(id: projectID)
    }

    private var editableStages: [NurseryPropagationStage] {
        guard let project else { return [] }
        return project.kind.mainPath + [.failed, .archived]
    }

    private var nextStage: NurseryPropagationStage? {
        guard let project else { return nil }
        if project.kind == .cutting, project.stage == .developing { return .potted }
        if project.kind == .airLayer, project.stage == .developing { return .potted }
        let path = project.kind.mainPath
        guard let index = path.firstIndex(of: project.stage), index + 1 < path.count else { return nil }
        return path[index + 1]
    }

    private var motherTrees: [Tree] {
        library.myTrees.sorted {
            MobileTreePresentation.title(for: $0)
                .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
        }
    }

    var body: some View {
        Group {
            if let project {
                formContent(project)
            } else {
                ContentUnavailableView("Project not found", systemImage: "leaf")
            }
        }
        .navigationTitle(project.map { $0.kind.singularTitle } ?? "Project")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { hydrate() }
        .onChange(of: projectID) { _, _ in hydrate() }
        .confirmationDialog(
            "Advance stage?",
            isPresented: $confirmAdvance,
            titleVisibility: .visible
        ) {
            Button("Advance") {
                if let advanced = library.advanceNurseryPropagationStage(id: projectID) {
                    stage = advanced
                }
                hydrate()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let next = nextStage, let project {
                Text(next.advanceActionTitle(for: project.kind))
            }
        }
        .confirmationDialog(
            "Mark failed?",
            isPresented: $confirmFail,
            titleVisibility: .visible
        ) {
            Button("Mark Failed", role: .destructive) {
                _ = library.markNurseryPropagationFailed(id: projectID)
                hydrate()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func formContent(_ project: NurseryPropagationProject) -> some View {
        Form {
            Section("Identity") {
                LabeledContent("Project code", value: project.projectCode)
                TextField("Botanical name", text: $botanicalName)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Botanical name")
                TextField("Common name / label", text: $commonName)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Common name / label")
                Picker("Mother plant", selection: $parentTreeID) {
                    Text(project.kind == .airLayer ? "Select mother plant" : "None")
                        .tag(Optional<UUID>.none)
                    ForEach(motherTrees) { tree in
                        Text(MobileTreePresentation.title(for: tree))
                            .tag(Optional(tree.id))
                    }
                }
                .accessibilityLabel("Mother plant")
            }

            Section("Current") {
                Picker("Stage", selection: $stage) {
                    ForEach(editableStages) { value in
                        Text(value.title(for: project.kind)).tag(value)
                    }
                }
                .accessibilityLabel("Stage")
                TextField("Quantity", text: $quantityText)
                    .keyboardType(.numberPad)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Quantity")
                Picker("Location", selection: $locationID) {
                    Text("None").tag(Optional<UUID>.none)
                    ForEach(library.orderedLocations) { location in
                        Text(location.name).tag(Optional(location.id))
                    }
                }
                .accessibilityLabel("Location")
                TextField("Notes", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Notes")
            }

            if project.kind == .cutting {
                Section("Technique") {
                    if let taken = project.cuttingTakenAt {
                        LabeledContent("Taken", value: taken.formatted(date: .abbreviated, time: .omitted))
                    }
                    if !project.cuttingClassificationDisplay.isEmpty {
                        LabeledContent("Classification", value: project.cuttingClassificationDisplay)
                    }
                }
            } else if project.kind == .airLayer {
                Section("Technique") {
                    if let started = project.airLayerStartedAt {
                        LabeledContent("Started", value: started.formatted(date: .abbreviated, time: .omitted))
                    }
                    if !project.airLayerMethodDisplay.isEmpty {
                        LabeledContent("Method", value: project.airLayerMethodDisplay)
                    }
                    if let root = project.airLayerRootDevelopment {
                        LabeledContent("Root development", value: root.title)
                    }
                    Toggle("Separated", isOn: $airLayerSeparated)
                        .accessibilityLabel("Separated from mother tree")
                    if airLayerSeparated {
                        DatePicker(
                            "Separation date",
                            selection: $airLayerSeparationDate,
                            displayedComponents: .date
                        )
                        .accessibilityLabel("Separation date")
                        TextField("Separation notes", text: $airLayerSeparationNotes, axis: .vertical)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .lineLimit(2...4)
                            .accessibilityLabel("Separation notes")
                    }
                }
            }

            Section("Actions") {
                Button("Save") { save() }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .accessibilityLabel("Save")
                if let next = nextStage, project.stage.isActive {
                    Button(next.advanceActionTitle(for: project.kind)) {
                        confirmAdvance = true
                    }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                }
                if project.stage.canCreateTree {
                    Button("Transfer to Tree…") {
                        isShowingTransfer = true
                    }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .accessibilityLabel("Transfer to Tree")
                }
                if project.stage.isActive {
                    Button("Mark Failed", role: .destructive) {
                        confirmFail = true
                    }
                    .font(FaloTypography.caption)
                }
            }

            if !project.orderedEvents.isEmpty {
                Section("Timeline") {
                    ForEach(project.orderedEvents) { event in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.kind.title)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(event.date.formatted(date: .abbreviated, time: .shortened))
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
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
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .scrollDismissesKeyboard(.interactively)
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .sheet(isPresented: $isShowingTransfer) {
            TransferNurseryPropagationToTreeSheet(projectID: projectID)
        }
    }

    private func hydrate() {
        guard let project else { return }
        botanicalName = project.botanicalName
        commonName = project.commonName
        quantityText = "\(project.quantity)"
        parentTreeID = project.parentTreeID
        locationID = project.locationID
        notes = project.notes
        stage = project.stage
        airLayerSeparated = project.airLayerSeparated
        airLayerSeparationDate = project.airLayerSeparationDate ?? .now
        airLayerSeparationNotes = project.airLayerSeparationNotes
    }

    private func save() {
        let qty = Int(quantityText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 1
        library.updateNurseryPropagationProject(
            id: projectID,
            botanicalName: botanicalName,
            commonName: commonName,
            parentTreeID: parentTreeID,
            quantity: qty,
            locationID: locationID,
            notes: notes,
            stage: stage,
            airLayerSeparated: project?.kind == .airLayer ? airLayerSeparated : nil,
            airLayerSeparationDate: project?.kind == .airLayer && airLayerSeparated
                ? airLayerSeparationDate
                : nil,
            airLayerSeparationNotes: project?.kind == .airLayer ? airLayerSeparationNotes : nil
        )
        hydrate()
    }
}

/// Mac Transfer to Tree — create Tree(s) from a nursery project.
private struct TransferNurseryPropagationToTreeSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let projectID: UUID

    @State private var countText = "1"
    @State private var locationID: UUID?
    @State private var statusMessage: String?

    private var project: NurseryPropagationProject? {
        library.nurseryPropagationProject(id: projectID)
    }

    private var locationOptions: [Location] {
        library.orderedLocations
    }

    private var canTransfer: Bool {
        guard let project, project.stage.canCreateTree else { return false }
        guard locationID != nil else { return false }
        let count = Int(countText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        return count > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                if let project {
                    Section {
                        LabeledContent("Project", value: project.projectCode)
                        LabeledContent("Stage", value: project.stage.title(for: project.kind))
                        LabeledContent(
                            "Remaining",
                            value: "\(max(project.quantity - project.createdTreeIDs.count, 0))"
                        )
                    }

                    Section("New Trees") {
                        TextField("Count", text: $countText)
                            .keyboardType(.numberPad)
                            .font(FaloTypography.caption)
                            .accessibilityLabel("Count")
                        Picker("Location", selection: $locationID) {
                            Text("Select Location").tag(Optional<UUID>.none)
                            ForEach(locationOptions) { location in
                                Text(location.name).tag(Optional(location.id))
                            }
                        }
                    }

                    if let statusMessage {
                        Section {
                            Text(statusMessage)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Transfer to Tree")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { transfer() }
                        .fontWeight(.semibold)
                        .disabled(!canTransfer)
                }
            }
            .onAppear {
                if locationID == nil {
                    locationID = project?.locationID ?? library.orderedLocations.first?.id
                }
                let remaining = max((project?.quantity ?? 1) - (project?.createdTreeIDs.count ?? 0), 1)
                countText = "\(remaining)"
            }
        }
        .tint(BonsaiWorldColors.accent)
        .preferredColorScheme(.light)
    }

    private func transfer() {
        guard let locationID else { return }
        let count = Int(countText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 1
        let created = library.createTreesFromNurseryPropagation(
            projectID: projectID,
            count: count,
            locationID: locationID
        )
        if created.isEmpty {
            statusMessage = "Could not create trees. Check genus, species, and bonsai name."
            return
        }
        dismiss()
    }
}

#Preview {
    NavigationStack {
        NurseryPropagationProfileView(projectID: UUID())
    }
    .environment(DemoLibrary.preview)
}
