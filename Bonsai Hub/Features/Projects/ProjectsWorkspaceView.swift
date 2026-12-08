//
//  ProjectsWorkspaceView.swift
//  Bonsai World
//
//  Projects — Active / Finished / Discarded, list + detail.
//

import SwiftUI

struct ProjectsWorkspaceView: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeProjectService.self) private var projectService
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService

    @State private var statusFilter: TreeProjectStatus = .active
    @State private var isPresentingNew = false
    @State private var linkTreeError: String?
    @State private var moveError: String?

    private var filtered: [TreeProject] {
        projectService.projects(status: statusFilter)
    }

    var body: some View {
        HSplitView {
            listColumn
                .frame(minWidth: 320, idealWidth: 400, maxWidth: 480)
            detailColumn
                .frame(minWidth: 420, maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle(
            "Projects",
            helpMessage: "Tree projects in progress. Open a project for steps, photos, and linked trees. Context Tools has New Project."
        )
        .sheet(isPresented: $isPresentingNew) {
            NewTreeProjectSheet { draft in
                do {
                    let created = try projectService.createProject(
                        title: draft.title,
                        goalNotes: draft.goalNotes,
                        purpose: draft.purpose,
                        styleID: draft.styleID,
                        genusID: draft.genusID,
                        speciesID: draft.speciesID,
                        cultivarID: draft.cultivarID,
                        treeIDs: draft.treeIDs
                    )
                    for treeID in draft.treeIDs {
                        _ = try? projectService.linkTree(projectID: created.id, treeID: treeID)
                    }
                    appState.selectedProjectID = created.id
                } catch {
                    moveError = error.localizedDescription
                }
            }
        }
        .alert("Could Not Save Project", isPresented: Binding(
            get: { moveError != nil },
            set: { if !$0 { moveError = nil } }
        )) {
            Button("OK", role: .cancel) { moveError = nil }
        } message: {
            Text(moveError ?? "")
        }
        .onAppear { consumeNewProjectRequest() }
        .onChange(of: appState.wantsNewProject) { _, wants in
            if wants { consumeNewProjectRequest() }
        }
    }

    private func consumeNewProjectRequest() {
        guard appState.wantsNewProject else { return }
        appState.wantsNewProject = false
        isPresentingNew = true
    }

    private var listColumn: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            HStack {
                Picker("Status", selection: $statusFilter) {
                    ForEach(TreeProjectStatus.allCases) { status in
                        Text("\(status.title) (\(projectService.projects(status: status).count))")
                            .tag(status)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Spacer(minLength: FaloSpacing.small)
                Button {
                    isPresentingNew = true
                } label: {
                    Label("New Project", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, FaloSpacing.large)

            ScrollView {
                LazyVStack(spacing: 0) {
                    if filtered.isEmpty {
                        Text("No \(statusFilter.title.lowercased()) projects.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(FaloSpacing.medium)
                    } else {
                        ForEach(filtered) { project in
                            Button {
                                appState.selectedProjectID = project.id
                            } label: {
                                projectRow(project)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.medium)
            }
            .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.bottom, FaloSpacing.medium)
        }
        .padding(.top, FaloSpacing.medium)
    }

    private func projectRow(_ project: TreeProject) -> some View {
        let selected = appState.selectedProjectID == project.id
        return HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(
                imageID: project.heroImageID,
                imageService: imageService,
                placeholderSystemImage: "rectangle.stack"
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(project.displayTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(project.projectCode.isEmpty ? "No PRJ code yet" : project.projectCode)
                    .font(.system(size: 12))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                Text("\(project.treeIDs.count) tree\(project.treeIDs.count == 1 ? "" : "s")")
                    .font(.system(size: 12))
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
        }
        .padding(FaloSpacing.small)
        .background(
            selected ? BonsaiWorldColors.accentSubtle : Color.clear,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var detailColumn: some View {
        if let id = appState.selectedProjectID,
           let project = projectService.project(id: id) {
            ProjectDetailPane(project: project) { message in
                moveError = message
            }
        } else {
            ContentUnavailableView(
                "Select a Project",
                systemImage: "rectangle.stack",
                description: Text("Choose a project in the list, or create a new one.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct ProjectDetailPane: View {
    @Environment(TreeProjectService.self) private var projectService
    @Environment(TreeService.self) private var treeService
    @Environment(AppState.self) private var appState
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageImportService.self) private var imageImportService
    @Environment(ImageService.self) private var imageService
    @Environment(TaskService.self) private var taskService
    @Environment(\.openWindow) private var openWindow

    let project: TreeProject
    var onError: (String) -> Void

    @State private var title: String = ""
    @State private var purpose: TreeProjectPurpose?
    @State private var styleID: UUID?
    @State private var treeToLink: UUID?
    @State private var confirmDiscard = false
    @State private var confirmMove = false
    @State private var showStyleSheet = false
    @State private var showPurposeSheet = false
    @State private var showLinkSheet = false
    @State private var editingStep: TreeProjectPlanStep?
    @State private var isAddingStep = false
    @State private var autoSaveTask: Task<Void, Never>?
    @State private var inspirationDropTargeted = false
    @State private var projectPhotosDropTargeted = false

    private static let autoSaveDebounceMilliseconds: UInt64 = 450
    private static let moduleThumbWidth: CGFloat = 72
    private static let stepDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private var linkedTrees: [Tree] {
        project.treeIDs.compactMap { treeService.getTree(id: $0) }
    }

    private var linkCandidates: [Tree] {
        treeService.treesInCare.filter { !project.treeIDs.contains($0.id) }
            .sorted { $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending }
    }

    private var styleOptions: [DetailPickerOption] {
        DetailPickerOption.map(referenceData.styles)
    }

    private var styleName: String {
        DetailOptionPickerRow.displayName(for: project.styleID, in: styleOptions)
    }

    private var genusName: String {
        if let id = project.genusID, let name = referenceData.genus(id: id)?.name { return name }
        if let id = linkedTrees.first?.genusID, let name = referenceData.genus(id: id)?.name { return name }
        return ""
    }

    private var speciesName: String {
        if let id = project.speciesID, let name = referenceData.species(id: id)?.name { return name }
        if let id = linkedTrees.first?.speciesID, let name = referenceData.species(id: id)?.name { return name }
        return ""
    }

    private var cultivarName: String {
        if let id = project.cultivarID, let name = referenceData.cultivar(id: id)?.name { return name }
        if let id = linkedTrees.first?.cultivarID, let name = referenceData.cultivar(id: id)?.name { return name }
        return ""
    }

    private var botanicalLabel: String {
        if let tree = linkedTrees.first, !tree.botanicalName.isEmpty {
            return tree.botanicalName
        }
        let parts = [genusName, speciesName].filter { !$0.isEmpty }
        var label = parts.joined(separator: " ")
        if !cultivarName.isEmpty {
            label = label.isEmpty ? cultivarName : "\(label) '\(cultivarName)'"
        }
        return label
    }

    private var linkedTreesChipTitle: String? {
        switch linkedTrees.count {
        case 0: return nil
        case 1: return linkedTrees[0].bonsaiName
        default: return "\(linkedTrees.count) trees"
        }
    }

    private var isActive: Bool { project.status == .active }

    private var nameFont: Font { .system(size: 20, weight: .semibold, design: .default) }

    var body: some View {
        FaloAdaptiveDesktopWorkspace(profile: .treeOverview) {
            TreeOverviewContentWidthReader { contentWidth in
                overviewGrid(contentWidth: contentWidth)
            }
        }
        .background(BonsaiWorldColors.canvas)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            syncFields()
            consumePendingQuickAction()
        }
        .onChange(of: project.id) { _, _ in
            autoSaveTask?.cancel()
            syncFields()
        }
        .onChange(of: title) { _, _ in scheduleAutoSave() }
        .onChange(of: purpose) { _, _ in scheduleAutoSave() }
        .onChange(of: styleID) { _, _ in scheduleAutoSave() }
        .onChange(of: appState.pendingProjectQuickAction) { _, _ in
            consumePendingQuickAction()
        }
        .onDisappear { autoSaveTask?.cancel() }
        .sheet(isPresented: $showStyleSheet) {
            styleSheet
        }
        .sheet(isPresented: $showPurposeSheet) {
            purposeSheet
        }
        .sheet(isPresented: $showLinkSheet) {
            linkTreeSheet
        }
        .sheet(item: $editingStep) { step in
            PlanStepEditorSheet(
                step: step,
                isNew: isAddingStep,
                canCreateTask: !linkedTrees.isEmpty,
                onSave: { saved in
                    savePlanStep(saved, isNew: isAddingStep)
                    editingStep = nil
                    isAddingStep = false
                },
                onCreateTask: { saved, workTypeID in
                    createTask(for: saved, workTypeID: workTypeID)
                },
                onCancel: {
                    editingStep = nil
                    isAddingStep = false
                }
            )
        }
        .confirmationDialog("Discard this project?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) {
                do {
                    _ = try projectService.discardProject(id: project.id)
                } catch {
                    onError(error.localizedDescription)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The project moves to Discarded. Linked trees stay as they are.")
        }
        .confirmationDialog(moveDialogTitle, isPresented: $confirmMove, titleVisibility: .visible) {
            Button("Move to Tree") {
                do {
                    let tree = try projectService.moveToTree(id: project.id)
                    appState.selectedTreeID = tree.id
                    appState.selectSection(.gardenTrees)
                } catch {
                    onError(error.localizedDescription)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(moveDialogMessage)
        }
    }

    private func overviewGrid(contentWidth: CGFloat) -> some View {
        let gap = TreeOverviewSpacing.cardGap
        let cardWidth = FaloGridMetrics.columnWidth(columns: 2, in: contentWidth, gap: gap)
        let fullWidth = TreeOverviewGridMetrics.spanWidth(4, in: contentWidth)
        let heroInnerWidth = max(0, fullWidth - (2 * TreeOverviewSpacing.cardPadding))
        let heroColumn = TreeOverviewGridMetrics.columnWidth(in: heroInnerWidth)
        let photoHeight = TreeOverviewGridMetrics.heroColumnHeight

        return VStack(alignment: .leading, spacing: gap) {
            projectHero(columnWidth: heroColumn, photoHeight: photoHeight)
                .frame(width: fullWidth, alignment: .topLeading)

            FaloEqualHeightRow(spacing: gap) {
                inspirationModule
                    .frame(width: cardWidth)
                projectPhotosModule
                    .frame(width: cardWidth)
            }

            projectPlanModule
                .frame(width: fullWidth, alignment: .topLeading)

            if !isActive {
                statusBar
                    .frame(width: fullWidth, alignment: .topLeading)
            }
        }
        .frame(width: contentWidth, alignment: .topLeading)
    }

    private func projectHero(columnWidth: CGFloat, photoHeight: CGFloat) -> some View {
        let wellWidth = min(columnWidth, TreeOverviewGridMetrics.heroPhotoWidth)
        let photoCount = project.inspirationImageIDs.count + project.imageIDs.count
        return HStack(alignment: .bottom, spacing: TreeOverviewSpacing.cardGap) {
            heroPhotoColumn(wellWidth: wellWidth, columnWidth: columnWidth, photoHeight: photoHeight, photoCount: photoCount)
            heroSummaryColumn(columnWidth: columnWidth, photoHeight: photoHeight)
            TreeOverviewCurrentStateCard(
                title: "Project",
                actionableRows: projectStateRows,
                fillsRowHeight: true,
                emptyMessage: "No project details yet."
            )
            .frame(width: columnWidth, height: photoHeight, alignment: .topLeading)

            projectKnowledgeTeaser
                .frame(width: columnWidth, height: photoHeight, alignment: .topLeading)
        }
        .padding(TreeOverviewSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .faloRaisedSurface()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Project overview")
    }

    @ViewBuilder
    private var projectKnowledgeTeaser: some View {
        if !styleName.isEmpty,
           let knowledge = FormsStylesKnowledge.styleKnowledgeTeaser(forStyleName: styleName) {
            TreeOverviewStyleKnowledgeTeaser(
                styleName: styleName,
                teaser: knowledge.teaser,
                fillsRowHeight: true,
                showsStyleNameHeadline: false,
                onOpenInKnowledge: {
                    appState.openHandbookTopic(.formsStyles(knowledge.lessonID))
                }
            )
        } else if !styleName.isEmpty {
            TreeOverviewStyleKnowledgeTeaser(
                styleName: styleName,
                teaser: "No Knowledge teaser for this style yet.",
                fillsRowHeight: true,
                showsStyleNameHeadline: false,
                onOpenInKnowledge: {
                    appState.openHandbookTopic(.formsStyles("overview"))
                }
            )
        } else {
            TreeOverviewSpeciesTeaser(
                scientificName: botanicalLabel,
                commonName: "",
                summaryLine: linkedTrees.isEmpty
                    ? "Link a tree or set target species"
                    : (linkedTrees.count == 1
                        ? "Linked: \(linkedTrees[0].bonsaiName)"
                        : "\(linkedTrees.count) linked trees"),
                onOpenProfile: nil,
                fillsRowHeight: true
            )
        }
    }

    private func heroPhotoColumn(
        wellWidth: CGFloat,
        columnWidth: CGFloat,
        photoHeight: CGFloat,
        photoCount: Int
    ) -> some View {
        HStack(spacing: 0) {
            ZStack(alignment: .bottomTrailing) {
                Group {
                    if let imageID = project.inspirationImageIDs.first ?? project.imageIDs.first {
                        ProjectHeroImage(imageID: imageID)
                            .onTapGesture(count: 2) {
                                let ids = project.inspirationImageIDs.isEmpty
                                    ? project.imageIDs
                                    : project.inspirationImageIDs
                                openViewer(imageID: imageID, in: ids)
                            }
                            .help("Double-click to open")
                    } else {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(BonsaiWorldColors.canvas)
                    }
                }
                .frame(width: wellWidth, height: photoHeight, alignment: .center)
                .clipped()

                if photoCount > 0 {
                    Text(photoCount == 1 ? "1 photo" : "\(photoCount) photos")
                        .font(FaloTypography.caption.weight(.medium))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background {
                            Capsule(style: .continuous)
                                .fill(BonsaiWorldColors.canvas.opacity(0.92))
                        }
                        .padding(FaloSpacing.small)
                }
            }
            .frame(width: wellWidth, height: photoHeight)
            .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
            .overlay {
                if inspirationDropTargeted {
                    RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                        .strokeBorder(BonsaiWorldColors.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                }
            }
            .bonsaiImageFileDrop(
                isEnabled: isActive,
                isTargeted: $inspirationDropTargeted
            ) { sources in
                Task { await importDroppedPhotos(sources, inspiration: true) }
            }

            Spacer(minLength: 0)
        }
        .frame(width: columnWidth, height: photoHeight, alignment: .leading)
    }

    private func heroSummaryColumn(columnWidth: CGFloat, photoHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            if isActive {
                TextField("Title", text: $title)
                    .textFieldStyle(.plain)
                    .font(nameFont)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            } else {
                Text(project.displayTitle)
                    .font(nameFont)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(2)
            }

            Text(project.projectCode.isEmpty ? "PRJ code after species is set" : project.projectCode)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .lineLimit(1)

            if !botanicalLabel.isEmpty {
                Text(botanicalLabel)
                    .font(FaloTypography.body.italic())
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(2)
            }

            // Style + Status live in Current State only (dedupe). Linked trees chip = glance.
            if let linkedTreesChipTitle {
                HStack(spacing: FaloSpacing.small) {
                    TreeOverviewStatusChip(title: linkedTreesChipTitle, systemImage: "leaf")
                }
            }

            heroIdentityCard
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .frame(width: columnWidth, height: photoHeight, alignment: .topLeading)
    }

    private var heroIdentityCard: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            DashboardMetricRow(title: "Genus", value: displayMetric(genusName), compact: true)
            DashboardMetricRow(title: "Species", value: displayMetric(speciesName), compact: true)
            DashboardMetricRow(
                title: "Trees",
                value: linkedTrees.isEmpty ? FaloDisplayValue.empty : "\(linkedTrees.count)",
                compact: true
            )
            if let resultID = project.resultTreeID,
               let result = treeService.getTree(id: resultID) {
                DashboardMetricRow(title: "Result", value: result.bonsaiName, compact: true)
            }
            Spacer(minLength: 0)
        }
        .padding(FaloSpacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .fill(BonsaiWorldColors.raisedSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    private var projectStateRows: [(label: String, value: String, systemImage: String, action: (() -> Void)?)] {
        var rows: [(label: String, value: String, systemImage: String, action: (() -> Void)?)] = [
            (
                "Status",
                project.status.title,
                "rectangle.stack",
                nil
            ),
            (
                "Purpose",
                purpose?.title ?? FaloDisplayValue.empty,
                "square.on.square",
                isActive ? { showPurposeSheet = true } : nil
            ),
            (
                "Style",
                displayMetric(styleName),
                "triangle",
                isActive ? { showStyleSheet = true } : nil
            )
        ]
        if linkedTrees.isEmpty {
            rows.append(
                (
                    "Linked",
                    FaloDisplayValue.empty,
                    "link",
                    nil
                )
            )
        } else {
            for tree in linkedTrees {
                rows.append(
                    (
                        "Linked",
                        tree.bonsaiName,
                        "leaf",
                        { appState.showTreeFromMap(treeID: tree.id) }
                    )
                )
            }
        }
        return rows
    }

    private var inspirationModule: some View {
        TreeOverviewModuleCard(
            title: "Inspiration",
            fillsRowHeight: true,
            footer: isActive
                ? AnyView(TreeOverviewAccentButton(title: "Add photo") { addPhotos(inspiration: true) })
                : nil
        ) {
            Text("Reference only — stays on the project.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            modulePhotoStrip(
                imageIDs: project.inspirationImageIDs,
                isInspiration: true,
                emptyText: isActive ? "Drop inspiration here" : "No inspiration photos"
            )
        }
        .overlay {
            if inspirationDropTargeted {
                RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                    .strokeBorder(BonsaiWorldColors.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
        }
        .bonsaiImageFileDrop(
            isEnabled: isActive,
            isTargeted: $inspirationDropTargeted
        ) { sources in
            Task { await importDroppedPhotos(sources, inspiration: true) }
        }
    }

    private var projectPhotosModule: some View {
        TreeOverviewModuleCard(
            title: "Project photos",
            fillsRowHeight: true,
            footer: isActive
                ? AnyView(TreeOverviewAccentButton(title: "Add photo") { addPhotos(inspiration: false) })
                : nil
        ) {
            Text("Moves to the tree on Move to Tree.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            modulePhotoStrip(
                imageIDs: project.imageIDs,
                isInspiration: false,
                emptyText: isActive ? "Drop project photos here" : "No project photos"
            )
        }
        .overlay {
            if projectPhotosDropTargeted {
                RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                    .strokeBorder(BonsaiWorldColors.accent, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
        }
        .bonsaiImageFileDrop(
            isEnabled: isActive,
            isTargeted: $projectPhotosDropTargeted
        ) { sources in
            Task { await importDroppedPhotos(sources, inspiration: false) }
        }
    }

    private func modulePhotoStrip(
        imageIDs: [UUID],
        isInspiration: Bool,
        emptyText: String
    ) -> some View {
        let thumbHeight = GalleryLayout.portraitSize(width: Self.moduleThumbWidth).height
        if imageIDs.isEmpty {
            return AnyView(
                Text(emptyText)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: thumbHeight, alignment: .leading)
            )
        }
        return AnyView(
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: FaloSpacing.small) {
                    ForEach(imageIDs, id: \.self) { imageID in
                        TreeListThumbnail(
                            imageID: imageID,
                            imageService: imageService,
                            onDoubleClick: {
                                openViewer(imageID: imageID, in: imageIDs)
                            },
                            width: Self.moduleThumbWidth,
                            height: thumbHeight,
                            placeholderSystemImage: "photo"
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                                .strokeBorder(
                                    isInspiration && imageID == project.inspirationImageIDs.first
                                        ? BonsaiWorldColors.accent
                                        : BonsaiWorldColors.border,
                                    lineWidth: isInspiration && imageID == project.inspirationImageIDs.first ? 2 : 1
                                )
                        }
                        .contextMenu {
                            if isActive {
                                if isInspiration {
                                    Button("Use as hero") {
                                        promoteInspirationHero(imageID)
                                    }
                                }
                                Button("Remove", role: .destructive) {
                                    removePhoto(imageID, inspiration: isInspiration)
                                }
                            }
                        }
                    }
                }
            }
            .frame(height: thumbHeight)
        )
    }

    private var projectPlanModule: some View {
        TreeOverviewModuleCard(
            title: "Project plan",
            titleAccessory: isActive
                ? AnyView(
                    Button("Add step") {
                        isAddingStep = true
                        editingStep = TreeProjectPlanStep(
                            sortOrder: (project.planSteps.map(\.sortOrder).max() ?? -1) + 1
                        )
                    }
                    .buttonStyle(.borderless)
                )
                : nil
        ) {
            if project.orderedPlanSteps.isEmpty {
                Text(
                    isActive
                        ? "Add timed steps for the design path. Optional: Add to Tasks when something is due."
                        : "No project plan."
                )
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    ForEach(Array(project.orderedPlanSteps.enumerated()), id: \.element.id) { index, step in
                        planStepRow(step, index: index)
                    }
                }
            }
        }
    }

    private func planStepRow(_ step: TreeProjectPlanStep, index: Int) -> some View {
        HStack(alignment: .top, spacing: FaloSpacing.small) {
            Button {
                toggleStepDone(step)
            } label: {
                Image(systemName: step.status == .done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(
                        step.status == .done ? BonsaiWorldColors.accent : BonsaiWorldColors.textTertiary
                    )
            }
            .buttonStyle(.plain)
            .disabled(!isActive)
            .help(step.status == .done ? "Mark planned" : "Mark done")

            VStack(alignment: .leading, spacing: 2) {
                Text("Step \(index + 1)")
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                Text(step.title.isEmpty ? "Untitled step" : step.title)
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .strikethrough(step.status == .done)
                let detail = step.notes.trimmingCharacters(in: .whitespacesAndNewlines)
                if !detail.isEmpty {
                    Text(detail)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(3)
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
            Spacer(minLength: 0)
            if isActive {
                Button("Edit") {
                    isAddingStep = false
                    editingStep = step
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(FaloSpacing.small)
        .background {
            RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                .fill(BonsaiWorldColors.raisedSurface)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    private func stepDetailLine(_ step: TreeProjectPlanStep) -> String {
        var parts: [String] = []
        let season = step.seasonYearLabel
        if !season.isEmpty { parts.append(season) }
        if let due = step.dueDate {
            parts.append(Self.stepDateFormatter.string(from: due))
        }
        if parts.isEmpty {
            parts.append("No timing yet")
        }
        parts.append(step.status.title)
        return parts.joined(separator: " · ")
    }

    private func toggleStepDone(_ step: TreeProjectPlanStep) {
        var updated = project
        guard let index = updated.planSteps.firstIndex(where: { $0.id == step.id }) else { return }
        updated.planSteps[index].status = step.status == .done ? .planned : .done
        persistProject(updated)
    }

    private func savePlanStep(_ step: TreeProjectPlanStep, isNew: Bool) {
        var updated = project
        if isNew {
            var next = step
            next.sortOrder = (updated.planSteps.map(\.sortOrder).max() ?? -1) + 1
            updated.planSteps.append(next)
        } else if let index = updated.planSteps.firstIndex(where: { $0.id == step.id }) {
            updated.planSteps[index] = step
        }
        persistProject(updated)
    }

    private func createTask(for step: TreeProjectPlanStep, workTypeID: UUID) {
        guard !linkedTrees.isEmpty else {
            onError("Link at least one tree before creating a task.")
            return
        }
        let due = step.timelineDate ?? Date.now
        do {
            let stepTitle = step.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let stepNotes = step.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            var taskNotes = "From project \(project.displayTitle)"
            if !stepNotes.isEmpty {
                taskNotes += "\n\n\(stepNotes)"
            }
            let task = try taskService.createTask(
                title: stepTitle.isEmpty ? "Project step" : stepTitle,
                workTypeID: workTypeID,
                treeIDs: linkedTrees.map(\.id),
                dueDate: due,
                notes: taskNotes
            )
            var withTask = step
            withTask.taskID = task.id
            if withTask.dueDate == nil {
                withTask.dueDate = due
            }
            let isNew = !project.planSteps.contains { $0.id == step.id }
            savePlanStep(withTask, isNew: isNew)
            isAddingStep = false
            editingStep = withTask
        } catch {
            onError(error.localizedDescription)
        }
    }

    private func persistProject(_ updated: TreeProject) {
        do {
            _ = try projectService.updateProject(updated)
        } catch {
            onError(error.localizedDescription)
        }
    }

    private var statusBar: some View {
        HStack(spacing: FaloSpacing.large) {
            Text("Status")
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Text(project.status.title)
                .font(FaloTypography.caption)
            if let finished = project.finishedDate {
                Label(
                    "Finished \(finished.formatted(date: .abbreviated, time: .omitted))",
                    systemImage: "checkmark.circle"
                )
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            if let discarded = project.discardedDate {
                Label(
                    "Discarded \(discarded.formatted(date: .abbreviated, time: .omitted))",
                    systemImage: "trash"
                )
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TreeOverviewSpacing.cardPadding)
        .padding(.vertical, FaloSpacing.small)
        .faloRaisedSurface()
    }

    private func displayMetric(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? FaloDisplayValue.empty : trimmed
    }

    private func consumePendingQuickAction() {
        guard let request = appState.pendingProjectQuickAction else { return }
        appState.clearPendingProjectQuickAction()
        guard isActive else { return }
        switch request.command {
        case .moveToTree:
            confirmMove = true
        case .changeStyle:
            showStyleSheet = true
        case .linkTree:
            showLinkSheet = true
        case .discard:
            confirmDiscard = true
        case .addInspirationPhoto:
            addPhotos(inspiration: true)
        case .addProjectPhoto:
            addPhotos(inspiration: false)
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

    private var styleSheet: some View {
        NavigationStack {
            Form {
                Picker("Style", selection: $styleID) {
                    Text("Select Style").tag(Optional<UUID>.none)
                    ForEach(styleOptions) { option in
                        Text(option.name).tag(Optional(option.id))
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Change Style")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        persistIdentityIfNeeded()
                        showStyleSheet = false
                    }
                }
            }
            .frame(minWidth: 360, minHeight: 180)
        }
    }

    private var purposeSheet: some View {
        NavigationStack {
            Form {
                Picker("Purpose", selection: $purpose) {
                    Text("Select Purpose").tag(Optional<TreeProjectPurpose>.none)
                    ForEach(TreeProjectPurpose.allCases) { option in
                        Text(option.title).tag(Optional(option))
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Change Purpose")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        persistIdentityIfNeeded()
                        showPurposeSheet = false
                    }
                }
            }
            .frame(minWidth: 360, minHeight: 180)
        }
    }

    private var linkTreeSheet: some View {
        NavigationStack {
            Form {
                if linkCandidates.isEmpty {
                    Text("No trees left to link.")
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(linkCandidates) { tree in
                        Button {
                            treeToLink = tree.id
                        } label: {
                            HStack(alignment: .center, spacing: FaloSpacing.medium) {
                                TreeListThumbnail(
                                    imageID: tree.listImageID,
                                    imageService: imageService,
                                    width: 40,
                                    height: 48
                                )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tree.bonsaiName)
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                        .lineLimit(1)
                                    Text(tree.botanicalName.isEmpty ? "—" : tree.botanicalName)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                if treeToLink == tree.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(BonsaiWorldColors.accent)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Link Tree")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        treeToLink = nil
                        showLinkSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Link") {
                        guard let treeToLink else { return }
                        do {
                            _ = try projectService.linkTree(projectID: project.id, treeID: treeToLink)
                            self.treeToLink = nil
                            showLinkSheet = false
                        } catch {
                            onError(error.localizedDescription)
                        }
                    }
                    .disabled(treeToLink == nil)
                }
            }
            .frame(minWidth: 420, minHeight: 360)
        }
    }

    private func syncFields() {
        title = project.title
        purpose = project.purpose
        styleID = project.styleID
    }

    private func scheduleAutoSave() {
        guard isActive else { return }
        autoSaveTask?.cancel()
        autoSaveTask = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: Self.autoSaveDebounceMilliseconds * 1_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            persistIdentityIfNeeded()
        }
    }

    private func persistIdentityIfNeeded() {
        var updated = project
        updated.title = title
        updated.purpose = purpose
        updated.styleID = styleID
        let styleChanged = updated.styleID != project.styleID
        let unchanged =
            updated.title == project.title
            && updated.purpose == project.purpose
            && !styleChanged
        guard !unchanged else { return }
        persistProject(updated)
        // One linked tree: Project style mirrors onto the Tree (design home stays Tree Shaping).
        if styleChanged, updated.treeIDs.count == 1, let treeID = updated.treeIDs.first {
            syncStyleToLinkedTree(treeID: treeID, styleID: updated.styleID)
        }
    }

    private func syncStyleToLinkedTree(treeID: UUID, styleID: UUID?) {
        guard var tree = treeService.getTree(id: treeID) else { return }
        guard tree.styleID != styleID else { return }
        tree.styleID = styleID
        do {
            _ = try treeService.updateTree(tree)
        } catch {
            onError(error.localizedDescription)
        }
    }

    private func openViewer(imageID: UUID, in imageIDs: [UUID]) {
        guard !imageIDs.isEmpty else { return }
        let context = TreeImageViewerContext(
            treeID: project.id,
            imageIDs: imageIDs,
            selectedImageID: imageID,
            displayContext: .galleryCard
        )
        openWindow(id: TreeImageViewerContext.windowID, value: context)
    }

    private func addPhotos(inspiration: Bool) {
        Task { @MainActor in
            do {
                let assets = try await imageImportService.importGalleryImagesFromFinder()
                guard !assets.isEmpty else { return }
                attachPhotoIDs(assets.map(\.id), inspiration: inspiration)
            } catch is CancellationError {
                return
            } catch ImageImportError.cancelled {
                return
            } catch {
                onError(error.localizedDescription)
            }
        }
    }

    private func importDroppedPhotos(_ sources: [ImageDropSource], inspiration: Bool) async {
        var ids: [UUID] = []
        for source in sources {
            do {
                let asset = try await imageImportService.importImage(from: source, asPrimary: false)
                ids.append(asset.id)
            } catch {
                continue
            }
        }
        guard !ids.isEmpty else { return }
        attachPhotoIDs(ids, inspiration: inspiration)
    }

    private func attachPhotoIDs(_ ids: [UUID], inspiration: Bool) {
        var updated = project
        if inspiration {
            for id in ids where !updated.inspirationImageIDs.contains(id) {
                updated.inspirationImageIDs.append(id)
            }
        } else {
            for id in ids where !updated.imageIDs.contains(id) {
                updated.imageIDs.append(id)
            }
        }
        do {
            _ = try projectService.updateProject(updated)
        } catch {
            onError(error.localizedDescription)
        }
    }

    private func promoteInspirationHero(_ imageID: UUID) {
        var updated = project
        updated.inspirationImageIDs.removeAll { $0 == imageID }
        updated.inspirationImageIDs.insert(imageID, at: 0)
        do {
            _ = try projectService.updateProject(updated)
        } catch {
            onError(error.localizedDescription)
        }
    }

    private func removePhoto(_ imageID: UUID, inspiration: Bool) {
        var updated = project
        if inspiration {
            updated.inspirationImageIDs.removeAll { $0 == imageID }
        } else {
            updated.imageIDs.removeAll { $0 == imageID }
        }
        do {
            _ = try projectService.updateProject(updated)
        } catch {
            onError(error.localizedDescription)
        }
    }
}

/// Large BF2 hero — higher resolution than gallery strip thumbs.
private struct ProjectHeroImage: View {
    let imageID: UUID

    @Environment(ImageService.self) private var imageService
    @State private var image: Image?
    @State private var didFail = false
    @State private var retryToken = 0

    var body: some View {
        let _ = imageService.presentationRevision
        Color.clear
            .overlay {
                if let image {
                    image
                        .resizable()
                        .scaledToFit()
                } else if didFail {
                    Image(systemName: "photo")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                } else {
                    ProgressView()
                        .controlSize(.regular)
                }
            }
            .clipped()
            .task(id: "\(imageID.uuidString)-\(imageService.presentationRevision)-\(retryToken)") {
                await load()
            }
            .onReceive(NotificationCenter.default.publisher(for: ImageService.missingImageRetry)) { _ in
                guard didFail else { return }
                retryToken += 1
            }
    }

    private func load() async {
        didFail = false
        do {
            let nsImage = try await imageService.loadDisplayNSImage(
                for: imageID,
                context: .galleryCard,
                maxPixelSize: 1600
            )
            image = Image(nsImage: nsImage)
        } catch {
            image = nil
            didFail = true
        }
    }
}

private struct PlanStepEditorSheet: View {
    @Environment(TaskService.self) private var taskService

    @State private var draft: TreeProjectPlanStep
    /// CI1 — grower must choose; never pre-selected.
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
                    TextField("Title — e.g. Bend main branch", text: $draft.title)
                    TextField("Details — approach, wire gauge, notes…", text: $draft.notes, axis: .vertical)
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
                        Button("Clear exact date") {
                            draft.dueDate = nil
                        }
                    }
                    Button("Use season date") {
                        applySeasonDate()
                    }
                    .disabled(draft.season == nil || draft.year == nil)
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
                                ? "Plan stays here. Optional: choose a Work Type and Add to Tasks when this step is due work."
                                : "Link a tree before adding this step to Tasks."
                        )
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Picker("Work Type", selection: $workTypeID) {
                            Text("Choose…").tag(Optional<UUID>.none)
                            ForEach(WorkTypeCategory.allCases) { category in
                                let types = taskService.workTypes(in: category)
                                if !types.isEmpty {
                                    Section(category.title) {
                                        ForEach(types) { type in
                                            Text(type.name).tag(Optional(type.id))
                                        }
                                    }
                                }
                            }
                        }
                        .disabled(!canCreateTask)
                        Button("Add to Tasks") {
                            guard let workTypeID else { return }
                            applySeasonDateIfNeeded()
                            onCreateTask(draft, workTypeID)
                        }
                        .disabled(!canAddToTasks)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isNew ? "Add Step" : "Edit Step")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        applySeasonDateIfNeeded()
                        onSave(draft)
                    }
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .frame(minWidth: 420, minHeight: 460)
        }
    }

    private func applySeasonDate() {
        guard let date = draft.timelineDate else { return }
        draft.dueDate = date
    }

    private func applySeasonDateIfNeeded() {
        if draft.dueDate == nil, draft.timelineDate != nil {
            applySeasonDate()
        }
    }
}

private struct NewProjectDraft {
    var title: String = ""
    var goalNotes: String = ""
    var purpose: TreeProjectPurpose?
    var styleID: UUID?
    var genusID: UUID?
    var speciesID: UUID?
    var cultivarID: UUID?
    var treeIDs: [UUID] = []
}

private struct NewTreeProjectSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService

    var onCreate: (NewProjectDraft) -> Void

    @State private var draft = NewProjectDraft()
    @State private var selectedTreeID: UUID?

    private var styleOptions: [DetailPickerOption] {
        DetailPickerOption.map(referenceData.styles)
    }

    private var trees: [Tree] {
        treeService.treesInCare.sorted {
            $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending
        }
    }

    /// Linked tree, or manual species when the project starts without a tree.
    private var canCreate: Bool {
        let titled = !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        guard titled else { return false }
        if selectedTreeID != nil { return true }
        return draft.speciesID != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $draft.title)
                    TextField("Goal / approach", text: $draft.goalNotes, axis: .vertical)
                        .lineLimit(3...6)
                    Picker("Purpose", selection: $draft.purpose) {
                        Text("Select Purpose").tag(Optional<TreeProjectPurpose>.none)
                        ForEach(TreeProjectPurpose.allCases) { option in
                            Text(option.title).tag(Optional(option))
                        }
                    }
                    Picker("Style", selection: $draft.styleID) {
                        Text("Select Style").tag(Optional<UUID>.none)
                        ForEach(styleOptions) { option in
                            Text(option.name).tag(Optional(option.id))
                        }
                    }
                }

                Section {
                    TreeBotanicalHierarchyPickers(
                        genusID: $draft.genusID,
                        speciesID: $draft.speciesID,
                        cultivarID: $draft.cultivarID
                    )
                    .disabled(selectedTreeID != nil)
                } header: {
                    Text("Target species")
                } footer: {
                    Text(
                        selectedTreeID == nil
                            ? "Required when the project has no linked tree yet (e.g. a new garden-centre tree)."
                            : "Taken from the linked tree. Unlink to set species manually."
                    )
                }

                Section {
                    linkTreeNoneRow
                    ForEach(trees) { tree in
                        linkTreeRow(tree)
                    }
                } header: {
                    Text("Link tree (optional)")
                } footer: {
                    Text("Add more trees on the project after create. Mini photos help you recognise the tree.")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Project")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        if let selectedTreeID {
                            draft.treeIDs = [selectedTreeID]
                            if let tree = treeService.getTree(id: selectedTreeID) {
                                draft.genusID = tree.genusID
                                draft.speciesID = tree.speciesID
                                draft.cultivarID = tree.cultivarID
                            }
                        } else {
                            draft.treeIDs = []
                        }
                        onCreate(draft)
                        dismiss()
                    }
                    .disabled(!canCreate)
                }
            }
            .frame(minWidth: 480, minHeight: 520)
        }
    }

    private var linkTreeNoneRow: some View {
        Button {
            selectedTreeID = nil
        } label: {
            HStack(spacing: FaloSpacing.medium) {
                Image(systemName: "circle.slash")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .frame(width: 40, height: 48)
                Text("None — species only")
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Spacer(minLength: 0)
                if selectedTreeID == nil {
                    Image(systemName: "checkmark")
                        .foregroundStyle(BonsaiWorldColors.accent)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func linkTreeRow(_ tree: Tree) -> some View {
        let selected = selectedTreeID == tree.id
        return Button {
            selectedTreeID = tree.id
            draft.genusID = tree.genusID
            draft.speciesID = tree.speciesID
            draft.cultivarID = tree.cultivarID
        } label: {
            HStack(alignment: .center, spacing: FaloSpacing.medium) {
                TreeListThumbnail(
                    imageID: tree.listImageID,
                    imageService: imageService,
                    width: 40,
                    height: 48
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(tree.bonsaiName)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(1)
                    Text(tree.botanicalName.isEmpty ? "—" : tree.botanicalName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if selected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(BonsaiWorldColors.accent)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
