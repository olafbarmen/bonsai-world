//
//  TreeProjectProfileView.swift
//  Bonsai World
//
//  Project detail — Mac ProjectDetailPane subset (hero, identity, links, plan).
//

import PhotosUI
import SwiftUI
import UIKit

struct TreeProjectProfileView: View {
    @Environment(DemoLibrary.self) private var library

    let projectID: UUID

    @State private var title = ""
    @State private var goalNotes = ""
    @State private var purpose: TreeProjectPurpose?
    @State private var styleID: UUID?
    @State private var styles: [Style] = []
    @State private var editingStep: TreeProjectPlanStep?
    @State private var isAddingStep = false
    @State private var confirmDiscard = false
    @State private var confirmMove = false
    @State private var linkTreeID: UUID?
    @State private var errorMessage: String?
    @State private var isShowingAddPhotoOptions = false
    @State private var addPhotoAsInspiration = true
    @State private var isPhotoPickerPresented = false
    @State private var isShowingCamera = false
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var photoPendingRemove: UUID?

    private var project: TreeProject? {
        library.treeProject(id: projectID)
    }

    private var isActive: Bool {
        project?.status == .active
    }

    private var linkedTrees: [Tree] {
        (project?.treeIDs ?? []).compactMap { library.tree(id: $0) }
    }

    private var availableTrees: [Tree] {
        let linked = Set(project?.treeIDs ?? [])
        return library.myTrees
            .filter { !linked.contains($0.id) }
            .sorted {
                $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending
            }
    }

    private var heroImageID: UUID? {
        project?.heroImageID
    }

    var body: some View {
        Group {
            if let project {
                content(project)
            } else {
                ContentUnavailableView("Project not found", systemImage: "rectangle.stack")
            }
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(project?.displayTitle ?? "Project")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar { toolbarContent }
        .sheet(item: $editingStep) { step in
            MobilePlanStepEditorSheet(
                step: step,
                isNew: isAddingStep,
                canCreateTask: !linkedTrees.isEmpty,
                onSave: { saved in
                    library.saveTreeProjectPlanStep(
                        projectID: projectID,
                        step: saved,
                        isNew: isAddingStep
                    )
                    editingStep = nil
                    isAddingStep = false
                },
                onCreateTask: { saved, workTypeID in
                    library.saveTreeProjectPlanStep(
                        projectID: projectID,
                        step: saved,
                        isNew: isAddingStep
                    )
                    isAddingStep = false
                    _ = library.addTaskFromTreeProjectStep(
                        projectID: projectID,
                        stepID: saved.id,
                        workTypeID: workTypeID
                    )
                    editingStep = library.treeProject(id: projectID)?
                        .planSteps.first { $0.id == saved.id }
                },
                onCancel: {
                    editingStep = nil
                    isAddingStep = false
                }
            )
        }
        .confirmationDialog("Discard this project?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) {
                library.discardTreeProject(id: projectID)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The project moves to Discarded. Linked trees stay as they are.")
        }
        .confirmationDialog(moveDialogTitle, isPresented: $confirmMove, titleVisibility: .visible) {
            Button("Move to Tree") {
                do {
                    _ = try library.moveTreeProjectToTree(id: projectID)
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(moveDialogMessage)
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
        .confirmationDialog("Remove this photo?", isPresented: Binding(
            get: { photoPendingRemove != nil },
            set: { if !$0 { photoPendingRemove = nil } }
        ), titleVisibility: .visible) {
            Button("Remove Photo", role: .destructive) {
                if let imageID = photoPendingRemove {
                    library.removePhoto(fromTreeProject: projectID, imageID: imageID)
                }
                photoPendingRemove = nil
            }
            Button("Cancel", role: .cancel) {
                photoPendingRemove = nil
            }
        }
        .alert("Couldn’t finish", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .onAppear { syncFields() }
        .onChange(of: projectID) { _, _ in syncFields() }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if isActive {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Add step") { beginAddStep() }
                    Button("Add Inspiration") {
                        addPhotoAsInspiration = true
                        isShowingAddPhotoOptions = true
                    }
                    Button("Add Project Photo") {
                        addPhotoAsInspiration = false
                        isShowingAddPhotoOptions = true
                    }
                    Button("Move to Tree") { confirmMove = true }
                        .disabled(linkedTrees.isEmpty)
                    Button("Discard", role: .destructive) { confirmDiscard = true }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
    }

    private var moveDialogTitle: String {
        linkedTrees.count <= 1 ? "Finish project on this tree?" : "Merge into a new tree?"
    }

    private var moveDialogMessage: String {
        if linkedTrees.count <= 1 {
            return "The project becomes Finished. The tree keeps its Bonsai Name. Project photos move to the tree; inspiration stays on the project."
        }
        return "Creates a new tree with the PRJ code. Source trees become Former (Merged to new tree). Project photos and history move to the new tree; inspiration stays on the project."
    }

    @ViewBuilder
    private func content(_ project: TreeProject) -> some View {
        List {
            heroSection(project)
            photoGalleriesSection(project)

            Section("Project") {
                if isActive {
                    TextField("Title", text: $title)
                        .onChange(of: title) { _, _ in persistIdentity() }
                    TextField("Goal / approach", text: $goalNotes, axis: .vertical)
                        .lineLimit(3...6)
                        .onChange(of: goalNotes) { _, _ in persistIdentity() }
                    Picker("Purpose", selection: $purpose) {
                        Text("Select Purpose").tag(Optional<TreeProjectPurpose>.none)
                        ForEach(TreeProjectPurpose.allCases) { option in
                            Text(option.title).tag(Optional(option))
                        }
                    }
                    .onChange(of: purpose) { _, _ in persistIdentity() }
                    Picker("Style", selection: $styleID) {
                        Text("Select Style").tag(Optional<UUID>.none)
                        ForEach(styles) { style in
                            Text(style.name).tag(Optional(style.id))
                        }
                    }
                    .onChange(of: styleID) { _, _ in persistIdentity() }
                } else {
                    LabeledContent("Title", value: project.displayTitle)
                    if !project.goalNotes.isEmpty {
                        Text(project.goalNotes)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    LabeledContent("Purpose", value: project.purpose?.title ?? FaloDisplayValue.empty)
                    LabeledContent("Style", value: styleName(project.styleID))
                }
                LabeledContent("Status", value: project.status.title)
                if !project.projectCode.isEmpty {
                    LabeledContent("Code", value: project.projectCode)
                }
            }
            .listRowBackground(BonsaiWorldColors.surface)

            Section("Linked trees") {
                if linkedTrees.isEmpty {
                    Text("No linked trees.")
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(linkedTrees) { tree in
                        NavigationLink(value: MobileRoute.tree(tree.id)) {
                            TreeRowView(tree: tree)
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if isActive {
                                Button("Unlink", role: .destructive) {
                                    library.unlinkTreeFromProject(projectID: projectID, treeID: tree.id)
                                }
                            }
                        }
                    }
                }
                if isActive, !availableTrees.isEmpty {
                    NavigationLink {
                        MobileSelectTreePicker(
                            treeID: $linkTreeID,
                            allowsNone: false,
                            excludedTreeIDs: Set(project.treeIDs),
                            navigationTitle: "Link Tree"
                        )
                    } label: {
                        MobileSelectedTreeLinkLabel(
                            title: "Link tree",
                            treeID: nil,
                            placeholder: "Choose…"
                        )
                    }
                    .onChange(of: linkTreeID) { _, newValue in
                        guard let newValue else { return }
                        library.linkTreeToProject(projectID: projectID, treeID: newValue)
                        linkTreeID = nil
                    }
                }
            }
            .listRowBackground(BonsaiWorldColors.surface)

            Section {
                if project.orderedPlanSteps.isEmpty {
                    Text(
                        isActive
                            ? "Add timed steps for the design path. Optional: Add to Tasks when something is due."
                            : "No project plan."
                    )
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(Array(project.orderedPlanSteps.enumerated()), id: \.element.id) { index, step in
                        planStepRow(step, index: index)
                    }
                }
            } header: {
                HStack {
                    Text("Project plan")
                    Spacer()
                    if isActive {
                        Button("Add step") { beginAddStep() }
                            .font(FaloTypography.caption)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private func heroSection(_ project: TreeProject) -> some View {
        Section {
            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                Group {
                    if let heroImageID {
                        MobileAssetImage(imageID: heroImageID)
                    } else {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(BonsaiWorldColors.canvas)
                    }
                }
                .frame(width: 112, height: 140)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))

                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(project.displayTitle)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(heroMetaLine(project))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text("Hero uses Inspiration first, then Project photos.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, FaloSpacing.small)
        }
        .listRowBackground(BonsaiWorldColors.raisedSurface)
    }

    @ViewBuilder
    private func photoGalleriesSection(_ project: TreeProject) -> some View {
        Section {
            photoGalleryBlock(
                title: "Inspiration",
                caption: "Reference only — stays on the project.",
                imageIDs: project.inspirationImageIDs,
                emptyText: isActive ? "Add inspiration photos" : "No inspiration photos",
                addTitle: "Add Inspiration",
                inspiration: true
            )
        }

        Section {
            photoGalleryBlock(
                title: "Project photos",
                caption: "Moves to the tree on Move to Tree.",
                imageIDs: project.imageIDs,
                emptyText: isActive ? "Add project photos" : "No project photos",
                addTitle: "Add Project Photo",
                inspiration: false
            )
        }
    }

    @ViewBuilder
    private func photoGalleryBlock(
        title: String,
        caption: String,
        imageIDs: [UUID],
        emptyText: String,
        addTitle: String,
        inspiration: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(title)
                .font(FaloTypography.body.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text(caption)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            if imageIDs.isEmpty {
                Text(emptyText)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(imageIDs, id: \.self) { imageID in
                            MobileAssetImage(imageID: imageID)
                                .frame(width: 72, height: 90)
                                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                                .contextMenu {
                                    if isActive {
                                        Button("Remove Photo", role: .destructive) {
                                            photoPendingRemove = imageID
                                        }
                                    }
                                }
                        }
                    }
                }
            }

            if isActive {
                Button(addTitle) {
                    addPhotoAsInspiration = inspiration
                    isShowingAddPhotoOptions = true
                }
                .font(FaloTypography.caption)
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func planStepRow(_ step: TreeProjectPlanStep, index: Int) -> some View {
        HStack(alignment: .top, spacing: FaloSpacing.small) {
            Button {
                library.toggleTreeProjectPlanStepDone(projectID: projectID, stepID: step.id)
            } label: {
                Image(systemName: step.status == .done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(
                        step.status == .done ? BonsaiWorldColors.accent : BonsaiWorldColors.textTertiary
                    )
            }
            .buttonStyle(.plain)
            .disabled(!isActive)
            .accessibilityLabel(step.status == .done ? "Mark planned" : "Mark done")

            Button {
                guard isActive else { return }
                isAddingStep = false
                editingStep = step
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Step \(index + 1)")
                        .font(FaloTypography.caption.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text(step.title.isEmpty ? "Untitled step" : step.title)
                        .font(FaloTypography.body.weight(.semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .strikethrough(step.status == .done)
                        .multilineTextAlignment(.leading)
                    let detail = step.notes.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !detail.isEmpty {
                        Text(detail)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                    }
                    Text(stepDetailLine(step))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    if step.taskID != nil {
                        Text("In Tasks")
                            .font(FaloTypography.caption.weight(.medium))
                            .foregroundStyle(BonsaiWorldColors.accent)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .disabled(!isActive)
        }
        .listRowBackground(BonsaiWorldColors.surface)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if isActive {
                Button("Delete", role: .destructive) {
                    library.deleteTreeProjectPlanStep(projectID: projectID, stepID: step.id)
                }
            }
        }
    }

    private func beginAddStep() {
        isAddingStep = true
        editingStep = TreeProjectPlanStep(
            sortOrder: (project?.planSteps.map(\.sortOrder).max() ?? -1) + 1
        )
    }

    private func heroMetaLine(_ project: TreeProject) -> String {
        var parts: [String] = [project.status.title]
        if !project.projectCode.isEmpty { parts.append(project.projectCode) }
        if let purpose = project.purpose {
            parts.append(purpose.title)
        }
        let style = styleName(project.styleID)
        if style != FaloDisplayValue.empty { parts.append(style) }
        let trees = linkedTrees.count
        if trees > 0 {
            parts.append(trees == 1 ? "1 tree" : "\(trees) trees")
        }
        return parts.joined(separator: " · ")
    }

    private func syncFields() {
        guard let project else { return }
        title = project.title
        goalNotes = project.goalNotes
        purpose = project.purpose
        styleID = project.styleID
        styles = library.orderedStyles
    }

    private func persistIdentity() {
        guard var project = project, isActive else { return }
        project.title = title
        project.goalNotes = goalNotes
        project.purpose = purpose
        project.styleID = styleID
        library.updateTreeProject(project)
    }

    private func styleName(_ id: UUID?) -> String {
        guard let id else { return FaloDisplayValue.empty }
        return styles.first { $0.id == id }?.name
            ?? library.orderedStyles.first { $0.id == id }?.name
            ?? FaloDisplayValue.empty
    }

    private func stepDetailLine(_ step: TreeProjectPlanStep) -> String {
        var parts: [String] = []
        let season = step.seasonYearLabel
        if !season.isEmpty { parts.append(season) }
        if let due = step.dueDate {
            parts.append(due.formatted(date: .abbreviated, time: .omitted))
        }
        if parts.isEmpty { parts.append("No timing yet") }
        parts.append(step.status.title)
        return parts.joined(separator: " · ")
    }

    private func importPickedItem(_ item: PhotosPickerItem) async {
        photoPickerItem = nil
        guard let jpeg = await MobilePhotoImport.jpeg(from: item) else { return }
        _ = library.addPhoto(
            toTreeProject: projectID,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName,
            inspiration: addPhotoAsInspiration
        )
    }

    private func importCameraImage(_ image: UIImage) {
        guard let jpeg = MobilePhotoImport.jpeg(from: image, fileName: "camera.jpg") else { return }
        _ = library.addPhoto(
            toTreeProject: projectID,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName,
            inspiration: addPhotoAsInspiration
        )
    }
}

// MARK: - Plan step editor

private struct MobilePlanStepEditorSheet: View {
    @State private var draft: TreeProjectPlanStep
    @State private var workTypeID: UUID?
    let isNew: Bool
    let canCreateTask: Bool
    var onSave: (TreeProjectPlanStep) -> Void
    var onCreateTask: (TreeProjectPlanStep, UUID) -> Void
    var onCancel: () -> Void

    init(
        step: TreeProjectPlanStep,
        isNew: Bool,
        canCreateTask: Bool,
        onSave: @escaping (TreeProjectPlanStep) -> Void,
        onCreateTask: @escaping (TreeProjectPlanStep, UUID) -> Void,
        onCancel: @escaping () -> Void
    ) {
        _draft = State(initialValue: step)
        _workTypeID = State(initialValue: nil)
        self.isNew = isNew
        self.canCreateTask = canCreateTask
        self.onSave = onSave
        self.onCreateTask = onCreateTask
        self.onCancel = onCancel
    }

    private var yearOptions: [Int] {
        let current = Calendar.current.component(.year, from: .now)
        return Array((current - 1)...(current + 12))
    }

    private var canAddToTasks: Bool {
        canCreateTask
            && workTypeID != nil
            && !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $draft.title)
                    TextField("Details", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...8)
                }

                Section("When") {
                    Picker("Season", selection: $draft.season) {
                        Text("None").tag(Optional<TreeProjectPlanSeason>.none)
                        ForEach(TreeProjectPlanSeason.allCases) { season in
                            Text(season.title).tag(Optional(season))
                        }
                    }
                    Picker("Year", selection: $draft.year) {
                        Text("None").tag(Optional<Int>.none)
                        ForEach(yearOptions, id: \.self) { year in
                            Text(String(year)).tag(Optional(year))
                        }
                    }
                    DatePicker(
                        "Exact date",
                        selection: Binding(
                            get: { draft.dueDate ?? draft.timelineDate ?? Date.now },
                            set: { draft.dueDate = $0 }
                        ),
                        displayedComponents: .date
                    )
                    if draft.dueDate != nil {
                        Button("Clear exact date") { draft.dueDate = nil }
                    }
                }

                Section("Status") {
                    Picker("Status", selection: $draft.status) {
                        ForEach(TreeProjectPlanStepStatus.allCases) { status in
                            Text(status.title).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Tasks") {
                    if draft.taskID != nil {
                        Text("This step is in Tasks.")
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    } else {
                        Text(
                            canCreateTask
                                ? "Plan stays here. Optional: choose a Work Type and Add to Tasks when due."
                                : "Link a tree before adding this step to Tasks."
                        )
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Picker("Work Type", selection: $workTypeID) {
                            Text("Choose…").tag(Optional<UUID>.none)
                            ForEach(CanonicalWorkTypeID.catalog) { type in
                                Text(type.name).tag(Optional(type.id))
                            }
                        }
                        .disabled(!canCreateTask)
                        Button("Add to Tasks") {
                            guard let workTypeID else { return }
                            if draft.dueDate == nil, let timeline = draft.timelineDate {
                                draft.dueDate = timeline
                            }
                            onCreateTask(draft, workTypeID)
                        }
                        .disabled(!canAddToTasks)
                    }
                }
            }
            .navigationTitle(isNew ? "Add Step" : "Edit Step")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if draft.dueDate == nil, let timeline = draft.timelineDate {
                            draft.dueDate = timeline
                        }
                        onSave(draft)
                    }
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
