//
//  MobileHomeView.swift
//  Bonsai World
//
//  Home dash — greeting, attention, tasks, and doorways into field worlds.
//  Not an editing surface: no filters, no New Tree.
//

import SwiftUI

struct MobileHomeView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    @Environment(\.openMobileTree) private var openMobileTree
    @Environment(\.scenePhase) private var scenePhase

    @State private var isAddingTree = false
    @State private var isShowingNotes = false
    @State private var isTakingPhoto = false
    @State private var weather = MobileWeatherService()
    @Bindable private var regional = MobileRegionalPreferences.shared

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: FaloSpacing.xSmall),
        count: 4
    )
    /// Light green, one step stronger across each row of four.
    private let doorwayGreens: [Double] = [0.06, 0.10, 0.14, 0.18]

    var body: some View {
        ZStack {
            BonsaiWorldColors.canvas
            GeometryReader { geo in
                let top = geo.frame(in: .global).minY
                FaloBonsaiWash(width: 176)
                    .position(x: geo.size.width - 112, y: 154 - top)
            }
            .allowsHitTesting(false)

            ScrollView {
                VStack(alignment: .leading, spacing: FaloSpacing.large) {
                    Text("Bonsai World")
                        .font(FaloTypography.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    greetingSection
                    libraryStatRow
                    todaySection
                    attentionSection
                    shortcutRow
                    myTreesSection
                    recentWorkSection
                    doorwaySection(title: "Garden", items: gardenDoorways)
                    doorwaySection(title: "Nursery", items: nurseryDoorways)
                    doorwaySection(title: "Yamadori", items: yamadoriDoorways)
                    doorwaySection(title: "Inventory", items: inventoryDoorways)
                    doorwaySection(title: "Media", items: mediaDoorways)
                    doorwaySection(title: "Knowledge", items: knowledgeDoorways)
                }
                .padding(.horizontal, FaloSpacing.large)
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.xLarge)
            }
        }
        .background(BonsaiWorldColors.canvas)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $isAddingTree) {
            NewTreeView { id in
                isAddingTree = false
                openMobileTree(id)
            }
            .environment(library)
        }
        .sheet(isPresented: $isShowingNotes) {
            homeNotesSheet
        }
        .sheet(isPresented: $isTakingPhoto) {
            MobileTakePhotoSheet()
                .environment(library)
        }
        .task { await refreshWeather() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await refreshWeather() }
        }
    }

    private var greetingSection: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(greetingLine)
                .font(FaloTypography.sectionHeading)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if !hasGrowerName {
                Text("Set your name in Settings.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            homeWeather
                .padding(.top, FaloSpacing.small)
        }
    }

    private var libraryStatRow: some View {
        HStack(spacing: FaloSpacing.xSmall) {
            libraryStatTile(title: "My Trees", value: library.myTrees.count, systemImage: "leaf", green: 0.08) {
                appendMobileRoute(.myTrees)
            }
            libraryStatTile(
                title: "Development Trees",
                value: developmentTreesCount,
                systemImage: "leaf.arrow.circlepath",
                green: 0.16
            )
            libraryStatTile(
                title: "Yamadori trees",
                value: yamadoriTreesCount,
                systemImage: "mountain.2",
                green: 0.26
            ) {
                appendMobileRoute(.yamadori)
            }
            libraryStatTile(
                title: "Shaping",
                value: shapingTreesCount,
                systemImage: "pencil.and.outline",
                green: 0.38
            )
        }
        .padding(.top, 52)
    }

    private func libraryStatTile(
        title: String,
        value: Int,
        systemImage: String,
        green: Double,
        action: (() -> Void)? = nil
    ) -> some View {
        let label = VStack(spacing: 2) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(BonsaiWorldColors.accent)
            Text(value.formatted())
                .font(FaloTypography.sectionHeading)
                .monospacedDigit()
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 78)
        .padding(.vertical, FaloSpacing.xSmall)
        .padding(.horizontal, 2)
        .background {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .fill(homeCardFill)
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .fill(BonsaiWorldColors.accent.opacity(green))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(value)")

        return Group {
            if let action {
                Button(action: action) { label }
                    .buttonStyle(.plain)
            } else {
                label
            }
        }
    }

    private var developmentTreesCount: Int {
        let names = [
            "seedling", "cutting", "nursery stock", "pre-bonsai", "prebonsai",
            "in training", "under utvikling", "in development", "development",
        ]
        let stageIDs = Set(
            library.referenceCatalog.treeStages.filter { stage in
                names.contains { $0.caseInsensitiveCompare(stage.name) == .orderedSame }
            }.map(\.id)
        )
        return library.myTrees.filter { tree in
            guard let id = tree.treeStageID else { return false }
            return stageIDs.contains(id)
        }.count
    }

    private var yamadoriTreesCount: Int {
        let methodIDs = Set(
            library.referenceCatalog.acquisitionMethods.filter {
                $0.name.caseInsensitiveCompare("yamadori") == .orderedSame
            }.map(\.id)
        )
        return library.trees.filter { tree in
            tree.isInCare && tree.acquisitionMethodID.map { methodIDs.contains($0) } == true
        }.count
    }

    private var shapingTreesCount: Int {
        library.trees.filter { tree in
            tree.isInCare && tree.shaping?.areas.values.contains(where: \.hasFilledField) == true
        }.count
    }

    private var shortcutRow: some View {
        HStack(alignment: .top, spacing: FaloSpacing.small) {
            shortcutButton(title: "Add Tree", systemImage: "plus", green: 0.06) {
                isAddingTree = true
            }
            shortcutButton(title: "Add Work", systemImage: "scissors", green: 0.10) {
                appendMobileRoute(.work)
            }
            shortcutButton(title: "Take Photo", systemImage: "camera", green: 0.14) {
                isTakingPhoto = true
            }
            shortcutButton(title: "Notes", systemImage: "list.bullet", green: 0.18) {
                isShowingNotes = true
            }
        }
    }

    private func shortcutButton(title: String, systemImage: String, green: Double, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: FaloSpacing.xSmall) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(width: 44, height: 44)
                    .background(BonsaiWorldColors.accent.opacity(green), in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                Text(title)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private var attentionSection: some View {
        let attention = library.treesNeedingAttention
        let rows = homeAlerts
        let collections = homeCollections
        return VStack(alignment: .leading, spacing: FaloSpacing.small) {
            EqualHeightBoxGrid(spacing: FaloSpacing.small) {
                adoptHeight { attentionBox(attention) }
                adoptHeight { alertsBox(rows) }
                adoptHeight { collectionBox(collections) }
                adoptHeight { libraryBox }
            }
            careCalendarBar
        }
    }

    private func attentionBox(_ trees: [Tree]) -> some View {
        equalBox(title: "Attention") {
            attentionCard(trees)
        }
    }

    private func alertsBox(_ rows: [HomeAlertRow]) -> some View {
        equalBox(title: "Alerts") {
            alertsCard(rows)
        }
    }

    private func collectionBox(_ collections: [Collection]) -> some View {
        equalBox(title: "Collection") {
            collectionCard(collections)
        }
    }

    private var libraryBox: some View {
        equalBox(title: "Library") {
            libraryCard
        }
    }

    private func equalBox<Card: View>(title: String, @ViewBuilder card: () -> Card) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader(title, showsViewAll: false, viewAll: {})
            card()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(homeCardFill, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The grid offers one height. This view takes that height, so the four boxes match.
    private func adoptHeight<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        AdoptProposedHeight {
            content()
                .clipped()
        }
    }

    private func attentionCard(_ trees: [Tree]) -> some View {
        let ordered = trees.sorted { $0.modifiedDate > $1.modifiedDate }
        let shown = Array(ordered.prefix(4))
        return VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            if ordered.isEmpty {
                Text("Nothing needs attention.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                Text(ordered.count == 1 ? "1 Tree" : "\(ordered.count) Trees")
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                ForEach(shown) { tree in
                    Button {
                        openMobileTree(tree.id)
                    } label: {
                        HStack(alignment: .center, spacing: 4) {
                            MobileTreeImage(tree: tree, style: .attentionRow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(MobileTreePresentation.title(for: tree))
                                    .font(FaloTypography.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    .lineLimit(1)
                                Text(tree.healthStatus.title)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(MobileTreePresentation.title(for: tree)), \(tree.healthStatus.title)")
                }
                viewAllButton {
                    appendMobileRoute(.carePage(.health))
                }
            }
        }
        .padding(FaloSpacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func alertsCard(_ rows: [HomeAlertRow]) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            if rows.isEmpty {
                Text("No active alerts")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(rows.prefix(4)) { row in
                    Button {
                        appendMobileRoute(row.route)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: row.systemImage)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.accent)
                                .frame(width: 14)
                            Text(row.title)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .lineLimit(2)
                            Spacer(minLength: 2)
                            if let value = row.value {
                                Text(value)
                                    .font(FaloCardTypography.sectionTitle)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    .monospacedDigit()
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                viewAllButton {
                    appendMobileRoute(.care)
                }
            }
        }
        .padding(FaloSpacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func collectionCard(_ collections: [Collection]) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            if collections.isEmpty {
                Text("No collections yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(collections.prefix(4)) { collection in
                    Button {
                        appendMobileRoute(.collection(collection.id))
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: collection.icon ?? "square.stack.3d.up")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.accent)
                                .frame(width: 14)
                            Text(collection.name)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Text(library.trees(in: collection).count.formatted())
                                .font(FaloCardTypography.sectionTitle)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .monospacedDigit()
                        }
                    }
                    .buttonStyle(.plain)
                }
                viewAllButton {
                    appendMobileRoute(.collections)
                }
            }
        }
        .padding(FaloSpacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader("Today's Overview", showsViewAll: false, viewAll: {})
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: FaloSpacing.xSmall), count: 4), spacing: FaloSpacing.xSmall) {
                overviewTile(title: "Tasks", value: todayTaskCount, systemImage: "checklist") {
                    appendMobileRoute(.tasks)
                }
                overviewTile(title: "Watering", value: taskCount(CanonicalWorkTypeID.watering), systemImage: "drop") {
                    appendMobileRoute(.carePage(.watering))
                }
                overviewTile(title: "Planned Work", value: plannedWorkCount, systemImage: "scissors") {
                    appendMobileRoute(.tasks)
                }
                overviewTile(title: "Fertilizing", value: taskCount(CanonicalWorkTypeID.fertilizing), systemImage: "leaf") {
                    appendMobileRoute(.carePage(.fertilizing))
                }
            }
        }
    }

    private var myTreesSection: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader("My Trees", showsViewAll: true) {
                appendMobileRoute(.myTrees)
            }
            if library.myTrees.isEmpty {
                Text("Empty")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(Array(library.myTrees.prefix(8))) { tree in
                            Button {
                                openMobileTree(tree.id)
                            } label: {
                                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                                    MobileTreeImage(tree: tree, style: .strip)
                                    Text(MobileTreePresentation.title(for: tree))
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                        .lineLimit(2)
                                        .frame(width: 76, alignment: .leading)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var recentWorkSection: some View {
        let latest = library.recentWork(limit: 1).first
        return VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader("Recent Work", showsViewAll: latest != nil) {
                appendMobileRoute(.work)
            }
            if let latest {
                Button {
                    if let treeID = latest.treeIDs.first {
                        openMobileTree(treeID)
                    } else {
                        appendMobileRoute(.work)
                    }
                } label: {
                    HStack(spacing: FaloSpacing.small) {
                        if let treeID = latest.treeIDs.first, let tree = library.tree(id: treeID) {
                            MobileTreeImage(tree: tree, style: .list)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(CanonicalWorkTypeID.name(for: latest.workTypeID))
                                .font(FaloTypography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(recentWorkSubtitle(latest))
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(FaloCardTypography.sectionTitle)
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
                    .padding(FaloSpacing.small)
                    .background(homeCardFill, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                Text("No work yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
    }

    private func doorwaySection(title: String, items: [(MobileRoute, String, String)]) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader(title, showsViewAll: false, viewAll: {})
            LazyVGrid(columns: columns, spacing: FaloSpacing.xSmall) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    Button {
                        appendMobileRoute(item.0)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.1)
                                .font(FaloTypography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                            Text(item.2)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, FaloSpacing.small)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                .fill(homeCardFill)
                            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                .fill(BonsaiWorldColors.accent.opacity(doorwayGreens[index % 4]))
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(item.1), \(item.2)")
                }
            }
        }
    }

    /// Three names, one line each. View All sits at the bottom of the box.
    private var libraryCard: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            libraryLine(.images, "Images")
            libraryLine(.handbook, "Bonsai Handbook")
            libraryLine(.speciesLibrary, "Species Library")
            Spacer(minLength: FaloSpacing.xSmall)
            viewAllButton {
                appendMobileRoute(.library)
            }
        }
        .padding(FaloSpacing.small)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func libraryLine(_ route: MobileRoute, _ title: String) -> some View {
        Button {
            appendMobileRoute(route)
        } label: {
            Text(title)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }

    private var homeCardFill: Color {
        BonsaiWorldColors.surface.opacity(0.92)
    }

    private var todayTaskCount: Int {
        library.pendingTasks(due: .today).count
    }

    private var plannedWorkCount: Int {
        library.pendingTasks(due: .today).filter {
            $0.workTypeID != CanonicalWorkTypeID.watering
                && $0.workTypeID != CanonicalWorkTypeID.fertilizing
        }.count
    }

    private func taskCount(_ workTypeID: UUID) -> Int {
        library.pendingTasks(due: .today).filter { $0.workTypeID == workTypeID }.count
    }

    /// Mac sidebar Garden: Trees, Collections, Locations.
    private var gardenDoorways: [(MobileRoute, String, String)] {
        [
            (.myTrees, "Trees", treeCountCaption),
            (.collections, "Collections", countCaption(library.collections.filter(\.isManual).count, "Collection", "Collections")),
            (.locations, "Locations", countCaption(library.orderedLocations.count, "Location", "Locations"))
        ]
    }

    /// Mac sidebar Nursery: Seeds, Cuttings, Air Layers.
    private var nurseryDoorways: [(MobileRoute, String, String)] {
        [
            (.seeds, "Seeds", seedsCaption),
            (.nurseryPropagationList(.cutting), "Cuttings", propagationCaption(.cutting)),
            (.nurseryPropagationList(.airLayer), "Air Layers", propagationCaption(.airLayer))
        ]
    }

    private var yamadoriDoorways: [(MobileRoute, String, String)] {
        [
            (.yamadori, "Yamadori", countCaption(library.orderedYamadoriTrips.count, "Trip", "Trips"))
        ]
    }

    /// Mac sidebar Inventory order. Stock Report is not on iPhone yet.
    private var inventoryDoorways: [(MobileRoute, String, String)] {
        [
            (.pots, "Pots", countCaption(library.orderedPots.count, "Pot", "Pots")),
            (.soil, "Soil", countCaption(library.orderedSoilMixes.count, "Mix", "Mixes")),
            (.inventoryKind(.fertilizer), "Fertilizers", stockKindCaption(.fertilizer)),
            (.inventoryKind(.wire), "Wire", stockKindCaption(.wire)),
            (.inventoryKind(.tool), "Tools", stockKindCaption(.tool)),
            (.inventoryKind(.chemical), "Chemicals", stockKindCaption(.chemical)),
            (.inventoryKind(.consumable), "Consumables", stockKindCaption(.consumable))
        ]
    }

    /// Mac sidebar Media. Videos and Documents are not on iPhone yet.
    private var mediaDoorways: [(MobileRoute, String, String)] {
        [
            (.images, "Images", imagesCaption)
        ]
    }

    private var knowledgeDoorways: [(MobileRoute, String, String)] {
        [
            (.bonsai(nil), "BonsAI", "Ask"),
            (.handbook, "Bonsai Handbook", "Reading"),
            (.careCalendar, "Care Calendar", "This year"),
            (.speciesLibrary, "Species Library", "Species"),
            (.fertilizerGuides, "Fertilizer Guides", "Guides"),
            (.seedStratification, "Seed Stratification", "Seeds")
        ]
    }

    /// Long thin bar. Opens this month's Care Calendar, the same entry Mac selects.
    private var careCalendarBar: some View {
        let garden = library.defaultGarden
        let season = HomeCalendarSeason.current(
            month: Calendar.current.component(.month, from: .now),
            hemisphere: garden?.hemisphere
        )
        let entry = CareCalendarKnowledge.entry(
            on: .now,
            hemisphere: garden?.hemisphere,
            season: garden?.season
        )
        return Button {
            if let entry {
                appendMobileRoute(.careCalendarEntry(entry.id))
            } else {
                appendMobileRoute(.careCalendar)
            }
        } label: {
            HStack(spacing: FaloSpacing.small) {
                Text("Care Calendar")
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Spacer(minLength: FaloSpacing.small)
                Text(season.title)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            .padding(.horizontal, FaloSpacing.small)
            .padding(.vertical, FaloSpacing.small)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background {
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .fill(homeCardFill)
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .fill(season.wash.opacity(0.22))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Care Calendar, \(season.title)")
    }

    private func viewAllButton(_ action: @escaping () -> Void) -> some View {
        Button("View All", action: action)
            .font(FaloTypography.caption)
            .buttonStyle(.plain)
            .foregroundStyle(BonsaiWorldColors.accent)
    }

    private func sectionHeader(_ title: String, showsViewAll: Bool, viewAll: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(FaloCardTypography.sectionTitle)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: FaloSpacing.small)
            if showsViewAll {
                Button("View All", action: viewAll)
                    .font(FaloTypography.caption)
                    .buttonStyle(.plain)
                    .foregroundStyle(BonsaiWorldColors.accent)
            }
        }
    }

    private func overviewTile(title: String, value: Int, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(BonsaiWorldColors.accent)
                Text(value.formatted())
                    .font(FaloTypography.sectionHeading)
                    .monospacedDigit()
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(title)
                    .font(.system(size: 10))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .padding(.vertical, FaloSpacing.xSmall)
            .padding(.horizontal, 2)
            .background(homeCardFill, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(value)")
    }

    private func recentWorkSubtitle(_ record: WorkRecord) -> String {
        let treeName: String = {
            guard let id = record.treeIDs.first, let tree = library.tree(id: id) else { return "" }
            return MobileTreePresentation.title(for: tree)
        }()
        let when = record.performedAt.formatted(date: .abbreviated, time: .omitted)
        if treeName.isEmpty { return when }
        return "\(treeName) · \(when)"
    }

    private var homeNotesSheet: some View {
        let noted = library.myTrees.filter {
            !$0.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return NavigationStack {
            Group {
                if noted.isEmpty {
                    ContentUnavailableView("No Notes", systemImage: "list.bullet", description: Text("Notes live on each tree."))
                } else {
                    List(noted) { tree in
                        Button {
                            isShowingNotes = false
                            openMobileTree(tree.id)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(MobileTreePresentation.title(for: tree))
                                    .font(FaloTypography.caption)
                                    .fontWeight(.semibold)
                                Text(tree.notes)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                                    .lineLimit(2)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { isShowingNotes = false }
                }
            }
        }
        .environment(library)
    }

    private var hasGrowerName: Bool {
        !library.growerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var greetingLine: String {
        let trimmed = library.growerName.trimmingCharacters(in: .whitespacesAndNewlines)
        let first = trimmed.split(separator: " ").first.map(String.init)
        if let first, !first.isEmpty {
            return "\(greetingWord), \(first)"
        }
        return greetingWord
    }

    private var homeWeather: some View {
        VStack(alignment: .leading, spacing: 2) {
            switch weather.state {
            case .idle, .loading:
                HStack(spacing: FaloSpacing.small) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Fetching current weather…")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            case .noGardenPosition:
                Text("No Garden position set")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            case .failed:
                Text("Weather unavailable")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            case .loaded:
                if let snapshot = weather.snapshot {
                    HStack(spacing: FaloSpacing.small) {
                        Image(systemName: snapshot.current.condition.systemImageName)
                            .font(.system(size: 21, weight: .medium))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(BonsaiWorldColors.accent)
                            .accessibilityHidden(true)
                        Text(regional.temperatureUnit.formatted(celsius: snapshot.current.temperatureCelsius))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .monospacedDigit()
                        Text(weatherConditionTitle(snapshot.current.condition))
                            .font(.system(size: 12))
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).year()))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
    }

    private func refreshWeather() async {
        let garden = library.defaultGarden
        await weather.refreshIfNeeded(latitude: garden?.latitude, longitude: garden?.longitude)
    }

    private func weatherConditionTitle(_ condition: WeatherSkyCondition) -> String {
        switch condition {
        case .clearSky: "Clear"
        case .mainlyClear: "Mainly clear"
        case .partlyCloudy: "Partly cloudy"
        case .overcast: "Overcast"
        case .fog: "Fog"
        case .drizzle, .freezingDrizzle: "Drizzle"
        case .rain: "Rain"
        case .freezingRain: "Freezing rain"
        case .rainShowers: "Showers"
        case .snow, .snowShowers: "Snow"
        case .thunderstorm: "Thunderstorm"
        }
    }

    private struct HomeAlertRow: Identifiable {
        var id: String
        var title: String
        var value: String?
        var systemImage: String
        var route: MobileRoute
    }

    private var homeAlerts: [HomeAlertRow] {
        var rows: [HomeAlertRow] = []
        let overdue = library.pendingTasks(due: .overdue)
        if !overdue.isEmpty {
            rows.append(HomeAlertRow(id: "overdue", title: "Overdue", value: overdue.count.formatted(), systemImage: "exclamationmark.circle", route: .tasks))
        }
        let health = library.treesNeedingAttention.count
        if health > 0 {
            rows.append(HomeAlertRow(id: "health", title: "Health", value: health.formatted(), systemImage: TreeHealthStatus.needsAttention.systemImage, route: .carePage(.health)))
        }
        let repotting = overdue.filter { $0.workTypeID == CanonicalWorkTypeID.repotting }.count
        if repotting > 0 {
            rows.append(HomeAlertRow(id: "repotting", title: "Repotting overdue", value: repotting.formatted(), systemImage: "arrow.triangle.2.circlepath", route: .carePage(.repotting)))
        }
        let winter = library.treesNeedingWinterCareChecklist(snapshot: weather.snapshot).count
        if winter > 0 {
            rows.append(HomeAlertRow(id: "winter", title: "Winter Care", value: winter.formatted(), systemImage: "snowflake", route: .carePage(.winter)))
        }
        let spring = library.treesNeedingSpringCareChecklist().count
        if spring > 0 {
            rows.append(HomeAlertRow(id: "spring", title: "Spring Care", value: spring.formatted(), systemImage: "leaf", route: .carePage(.spring)))
        }
        let greenhouse = library.locationsNeedingGreenhouseSpringCheck().count
        if greenhouse > 0 {
            rows.append(HomeAlertRow(id: "greenhouse", title: "Greenhouse check", value: greenhouse.formatted(), systemImage: "thermometer.sun", route: .carePage(.spring)))
        }
        let placement = library.placementGapTrees().count
        if placement > 0 {
            rows.append(HomeAlertRow(id: "placement", title: "Placement gaps", value: placement.formatted(), systemImage: "mappin.and.ellipse", route: .carePage(.placement)))
        }
        if let snapshot = weather.snapshot {
            for risk in WeatherRiskAssessment.todaysRisks(for: snapshot) {
                rows.append(HomeAlertRow(id: "weather-\(risk)", title: risk, value: nil, systemImage: "exclamationmark.triangle", route: .locations))
            }
        }
        return rows
    }

    private var homeCollections: [Collection] {
        library.collections
            .filter(\.isManual)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var greetingWord: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var treeCountCaption: String {
        let count = library.myTrees.count
        if count == 0 { return "Empty" }
        return count == 1 ? "1 Tree" : "\(count) Trees"
    }

    private var seedsCaption: String {
        let total = library.orderedSeedBatches.count
        let active = library.activeSeedBatchCount
        if total == 0 { return "Empty" }
        if active == total { return countCaption(total, "Batch", "Batches") }
        return "\(active) active"
    }

    private func propagationCaption(_ kind: NurseryPropagationKind) -> String {
        let projects = library.nurseryPropagationProjects(kind: kind)
        let active = projects.filter(\.isActive).count
        if projects.isEmpty { return "Empty" }
        return active == 1 ? "1 active" : "\(active) active"
    }

    private func stockKindCaption(_ kind: InventoryStockKind) -> String {
        let items = library.orderedInventoryStock.filter { $0.kind == kind }
        let low = items.filter { library.isInventoryLowStock($0) }.count
        if items.isEmpty { return "Empty" }
        if low > 0 { return low == 1 ? "1 low" : "\(low) low" }
        return countCaption(items.count, "Item", "Items")
    }

    private var imagesCaption: String {
        countCaption(library.orderedImageAssets.count, "Photo", "Photos")
    }

    private func countCaption(_ count: Int, _ singular: String, _ plural: String) -> String {
        if count == 0 { return "Empty" }
        if count == 1 { return "1 \(singular)" }
        return "\(count) \(plural)"
    }
}

/// Attention, Alerts, Collection and Library. Two columns, every box the height of the tallest.
private struct EqualHeightBoxGrid: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let cellWidth = max(0, (width - spacing) / 2)
        let cellHeight = tallestHeight(subviews, width: cellWidth)
        return CGSize(width: width, height: cellHeight * 2 + spacing)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cellWidth = max(0, (bounds.width - spacing) / 2)
        let cellHeight = tallestHeight(subviews, width: cellWidth)
        for (index, subview) in subviews.enumerated() {
            let column = CGFloat(index % 2)
            let row = CGFloat(index / 2)
            subview.place(
                at: CGPoint(
                    x: bounds.minX + column * (cellWidth + spacing),
                    y: bounds.minY + row * (cellHeight + spacing)
                ),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: cellWidth, height: cellHeight)
            )
        }
    }

    /// Every box matches the tallest one, so a short Attention box cannot cover Collection.
    private func tallestHeight(_ subviews: Subviews, width: CGFloat) -> CGFloat {
        subviews
            .map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
            .max() ?? 0
    }
}

/// Uses the offered height. With no offered height, uses the content height.
private struct AdoptProposedHeight: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let child = subviews.first
        let width = proposal.width ?? child?.sizeThatFits(proposal).width ?? 0
        let height = proposal.height ?? child?.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)).height ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: bounds.origin,
            anchor: .topLeading,
            proposal: ProposedViewSize(width: bounds.width, height: bounds.height)
        )
    }
}

/// The four seasons of the year, for the Care Calendar bar.
/// Wash strength matches the light green boxes.
private enum HomeCalendarSeason {
    case spring
    case summer
    case autumn
    case winter

    var title: String {
        switch self {
        case .spring: "Spring"
        case .summer: "Summer"
        case .autumn: "Autumn"
        case .winter: "Winter"
        }
    }

    var wash: Color {
        switch self {
        case .spring: BonsaiWorldColors.accent
        case .summer: Color(.sRGB, red: 0.72, green: 0.58, blue: 0.18, opacity: 1)
        case .autumn: BonsaiWorldColors.statusAttention
        case .winter: BonsaiWorldColors.statusInformation
        }
    }

    /// Northern March–May is spring. Southern months are six months ahead.
    static func current(month: Int, hemisphere: GardenHemisphere?) -> HomeCalendarSeason {
        let shifted = hemisphere == .southern ? ((month + 5) % 12) + 1 : month
        switch shifted {
        case 3, 4, 5: return .spring
        case 6, 7, 8: return .summer
        case 9, 10, 11: return .autumn
        default: return .winter
        }
    }
}

/// Falo mark, faded into the canvas at the top trailing corner.
private struct FaloBonsaiWash: View {
    var width: CGFloat

    var body: some View {
        Image("FaloBonsaiWash")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .blendMode(.multiply)
            .opacity(0.88)
            .mask(
                RadialGradient(
                    colors: [.black, .black.opacity(0.45), .clear],
                    center: .center,
                    startRadius: width * 0.18,
                    endRadius: width * 0.52
                )
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

#Preview {
    NavigationStack {
        MobileHomeView()
    }
    .environment(DemoLibrary.preview)
}
