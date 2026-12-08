//
//  MobileCareWorkspaceView.swift
//  Bonsai World
//
//  Care module — Mac Care page picker + due/recent/register/bags/checklists.
//

import SwiftUI

/// Mac Care destinations (CarePage titles / order).
enum MobileCarePage: String, CaseIterable, Identifiable, Hashable, Sendable {
    case watering
    case fertilizing
    case placement
    case winter
    case spring
    case repotting
    case health
    case seasonal

    var id: Self { self }

    var title: String {
        switch self {
        case .watering: "Watering"
        case .fertilizing: "Fertilizing"
        case .placement: "Placement"
        case .winter: "Winter Care"
        case .spring: "Spring Care"
        case .repotting: "Repotting"
        case .health: "Health"
        case .seasonal: "Seasonal Care"
        }
    }

    static let primaryPickerCases: [MobileCarePage] = [
        .watering, .fertilizing, .placement, .winter, .spring
    ]

    var isPrimary: Bool { Self.primaryPickerCases.contains(self) }

    /// Same copy as Mac Care Help.
    var helpMessage: String {
        switch self {
        case .watering: CarePageHelp.watering
        case .fertilizing: CarePageHelp.fertilizing
        case .placement: CarePageHelp.placement
        case .winter: CarePageHelp.winter
        case .spring: CarePageHelp.spring
        case .repotting: CarePageHelp.repotting
        case .health: CarePageHelp.health
        case .seasonal: CarePageHelp.seasonal
        }
    }
}

/// Care front. Four boxes across, then the chosen page's list underneath.
struct MobileCareFrontView: View {
    @Environment(DemoLibrary.self) private var library

    @State private var selected: MobileCarePage?

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: FaloSpacing.xSmall),
        count: 4
    )
    private let greens: [Double] = [0.06, 0.10, 0.14, 0.18]

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            LazyVGrid(columns: columns, spacing: FaloSpacing.xSmall) {
                ForEach(Array(MobileCarePage.allCases.enumerated()), id: \.element) { index, page in
                    careBox(page, index: index)
                }
            }
            .padding(.horizontal, FaloSpacing.large)
            .padding(.top, FaloSpacing.small)

            if let selected {
                Text(selected.title)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .padding(.horizontal, FaloSpacing.large)
                    .accessibilityAddTraits(.isHeader)
                MobileCareWorkspaceView(initialPage: selected, showsPagePicker: false)
                    .id(selected)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Care")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if selected == nil {
                ToolbarItem(placement: .topBarTrailing) {
                    MobileContextualHelpButton(
                        title: "Care",
                        message: "Care pages for watering, fertilizing, placement, winter, spring, repotting, health, and seasonal work. Open a page to see due tasks and register work."
                    )
                }
            }
        }
    }

    private func careBox(_ page: MobileCarePage, index: Int) -> some View {
        let count = alertCount(page)
        let isSelected = selected == page
        return Button {
            selected = page
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(page.title)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .multilineTextAlignment(.leading)
                if count > 0 {
                    Text(count.formatted())
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 4)
            .padding(.vertical, FaloSpacing.small)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .fill(BonsaiWorldColors.surface.opacity(0.92))
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .fill(BonsaiWorldColors.accent.opacity(isSelected ? 0.38 : greens[index % 4]))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count > 0 ? "\(page.title), \(count)" : page.title)
    }

    /// Count of what that Care page treats as needing attention.
    private func alertCount(_ page: MobileCarePage) -> Int {
        switch page {
        case .watering:
            return library.careDueThisMonth(workTypeIDs: [CanonicalWorkTypeID.watering])
                .filter {
                    Calendar.current.startOfDay(for: $0.dueDate)
                        <= Calendar.current.startOfDay(for: .now)
                }
                .count
        case .fertilizing:
            return library.careDueThisMonth(workTypeIDs: [CanonicalWorkTypeID.fertilizing]).count
        case .placement:
            let missing = library.myTrees.filter { library.location(id: $0.locationID) == nil }.count
            return library.placementGapTrees().count + missing
        case .winter:
            return library.treesNeedingWinterCareChecklist().count
        case .spring:
            return library.treesNeedingSpringCareChecklist().count
                + library.locationsNeedingGreenhouseSpringCheck().count
        case .repotting:
            return library.careDueThisYear(workTypeIDs: [CanonicalWorkTypeID.repotting]).count
        case .health:
            return library.treesNeedingAttention.count
        case .seasonal:
            let byType = library.careDueThisMonth(workTypeIDs: DemoLibrary.careSeasonalWorkTypeIDs)
            let byKind = library.careDueThisMonth(systemKinds: DemoLibrary.careSeasonalSystemKinds)
            var seen = Set<String>()
            return (byType + byKind).filter { seen.insert($0.id).inserted }.count
        }
    }
}

struct MobileCareWorkspaceView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.openMobileTree) private var openMobileTree
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    @Bindable private var prefs = MobileRegionalPreferences.shared

    @State private var page: MobileCarePage
    private let showsPagePicker: Bool

    init(initialPage: MobileCarePage = .watering, showsPagePicker: Bool = true) {
        _page = State(initialValue: initialPage)
        self.showsPagePicker = showsPagePicker
    }
    @State private var workSheet: CareWorkSheetRequest?
    @State private var postponeItem: DemoLibrary.MobileTaskItem?
    @State private var isAddTaskPresented = false
    @State private var addTaskWorkTypeID = CanonicalWorkTypeID.watering
    @State private var isRegisterPresented = false
    @State private var registerWorkTypeID = CanonicalWorkTypeID.watering
    @State private var registerTreeID: UUID?
    @State private var bagEnrollPresented = false
    @State private var bagEnrollSelection: Set<UUID> = []
    @State private var bagDueSelection: Set<UUID> = []
    @State private var winterStep: WinterCareStep = .washPot
    @State private var winterSelection: Set<UUID> = []
    @State private var springSelection: Set<UUID> = []
    @State private var greenhouseSelection: Set<UUID> = []
    @State private var placementSelection: Set<UUID> = []
    @State private var placementStatusMessage: String?
    @State private var waterAllMessage: String?
    @State private var weather = MobileWeatherService()
    @State private var fertilizerKind: FertilizerKind = .juniper
    @State private var fertilizerStage: FertilizerStage = .development
    @State private var fertilizerHealth: FertilizerHealth = .healthy
    @State private var fertilizerSeason: FertilizerSeason = .spring
    @State private var fertilizerGrowth: FertilizerGrowth = .activeExtension
    private let wateringEngine = WateringEngine()
    private let winterEngine = WinterEngine()
    private let fertilizerEngine = FertilizerEngine()

    private struct CareWorkSheetRequest: Identifiable {
        var id: String
        let treeID: UUID
        let workTypeID: UUID
        let completingTaskID: UUID?
        let completingScheduleID: UUID?
    }

    var body: some View {
        VStack(spacing: 0) {
            if showsPagePicker {
                pagePicker
            }
            content
        }
        .background(BonsaiWorldColors.canvas)
        .modifier(CarePageNavigationTitle(isShown: showsPagePicker))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(title: page.title, message: page.helpMessage)
            }
        }
        .sheet(item: $workSheet) { request in
            AddWorkLogView(
                treeID: request.treeID,
                initialWorkTypeID: request.workTypeID,
                completingTaskID: request.completingTaskID,
                completingScheduleID: request.completingScheduleID
            )
        }
        .sheet(item: $postponeItem) { item in
            PostponeTaskSheet(item: item)
        }
        .sheet(isPresented: $isAddTaskPresented) {
            NewTaskView(
                onCreated: { _ in isAddTaskPresented = false },
                initialWorkTypeID: addTaskWorkTypeID
            )
        }
        .sheet(isPresented: $isRegisterPresented) {
            MobileCareRegisterWorkSheet(
                workTypeID: registerWorkTypeID,
                preselectedTreeID: registerTreeID
            )
        }
        .sheet(isPresented: $bagEnrollPresented) {
            MobileCareBagEnrollSheet(selection: $bagEnrollSelection) {
                library.startFertilizerBags(on: Array(bagEnrollSelection))
                bagEnrollPresented = false
                bagEnrollSelection = []
            }
        }
    }

    private var pagePicker: some View {
        Menu {
            ForEach(MobileCarePage.allCases) { value in
                Button {
                    page = value
                } label: {
                    if page == value {
                        Label(value.title, systemImage: "checkmark")
                    } else {
                        Text(value.title)
                    }
                }
            }
        } label: {
            HStack(spacing: FaloSpacing.xSmall) {
                Text(page.title)
                    .font(FaloTypography.caption.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(FaloCardTypography.sectionTitle)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .padding(.horizontal, FaloSpacing.large)
        .padding(.vertical, FaloSpacing.small)
        .background(BonsaiWorldColors.canvas)
        .accessibilityLabel("Care page")
        .accessibilityValue(page.title)
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case .watering:
            wateringPage
        case .fertilizing:
            fertilizingPage
        case .repotting:
            standardWorkPage(
                workTypeID: CanonicalWorkTypeID.repotting,
                due: library.careDueThisYear(workTypeIDs: [CanonicalWorkTypeID.repotting]),
                emptyDue: "No repotting needed through this year.",
                help: "Needs Repotting from Tasks through this year. Register when you repot."
            )
        case .placement:
            placementPage
        case .health:
            healthPage
        case .seasonal:
            seasonalPage
        case .winter:
            winterPage
        case .spring:
            springPage
        }
    }

    // MARK: - Watering

    private var wateringPage: some View {
        let due = library.careDueThisMonth(workTypeIDs: [CanonicalWorkTypeID.watering])
            .filter {
                Calendar.current.startOfDay(for: $0.dueDate)
                    <= Calendar.current.startOfDay(for: .now)
            }
        let recent = library.recentCareWork(workTypeID: CanonicalWorkTypeID.watering)
        let weatherGroups = wateringLocationRiskGroups
        return List {
            Section {
                Text("Due from Tasks (Remind only). Register as Work. Weather and Heat watch are advisory only.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            wateringWeatherSection(groups: weatherGroups)
            careActionRow(
                addLabel: "Add Task…",
                registerLabel: "Register Watering…",
                workTypeID: CanonicalWorkTypeID.watering
            ) {
                Button("Water All Due") {
                    let n = library.waterAllDue()
                    waterAllMessage = n == 0
                        ? "Nothing due to water."
                        : "Watered \(n) tree\(n == 1 ? "" : "s")."
                }
                .font(FaloTypography.caption)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            }
            if let waterAllMessage {
                Section {
                    Text(waterAllMessage)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
            dueSection(title: "Due now", items: due, empty: "No watering due.")
            recentSection(title: "Recent Watering", records: recent)
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .task {
            let garden = library.defaultGarden
            await weather.refreshIfNeeded(
                latitude: garden?.latitude,
                longitude: garden?.longitude
            )
            library.refreshWeatherAlertsNotification(using: weather)
        }
    }

    private struct WateringLocationRiskGroup: Identifiable {
        var id: UUID
        var locationName: String
        var risks: [String]
        var heatWatchActive: Bool
    }

    /// Mac CareWateringView.wateringLocationRiskGroups — default Garden weather only.
    private var wateringLocationRiskGroups: [WateringLocationRiskGroup] {
        guard let snapshot = weather.snapshot,
              let defaultGardenID = library.defaultGarden?.id
        else { return [] }

        let treeIDs = wateringRiskTreeIDs
        var locationIDs: [UUID] = []
        var seenLocation = Set<UUID>()
        for treeID in treeIDs {
            guard let tree = library.tree(id: treeID) else { continue }
            if seenLocation.insert(tree.locationID).inserted {
                locationIDs.append(tree.locationID)
            }
        }

        var groups: [WateringLocationRiskGroup] = []
        for locationID in locationIDs {
            guard let location = library.location(id: locationID),
                  location.gardenID == defaultGardenID
            else { continue }
            let heatWatch = heatWatchEnabled(forLocationID: locationID, among: treeIDs)
            let advice = wateringEngine.advice(
                environment: location.environment,
                snapshot: snapshot,
                heatWatchEnabled: heatWatch
            )
            guard advice.hasContent else { continue }
            groups.append(
                WateringLocationRiskGroup(
                    id: location.id,
                    locationName: location.name,
                    risks: advice.lines,
                    heatWatchActive: advice.heatWatchActive
                )
            )
        }
        return groups
    }

    private var wateringRiskTreeIDs: [UUID] {
        let due = library.careDueThisMonth(workTypeIDs: [CanonicalWorkTypeID.watering])
            .filter {
                Calendar.current.startOfDay(for: $0.dueDate)
                    <= Calendar.current.startOfDay(for: .now)
            }
        let dueRemind = due.compactMap { item -> UUID? in
            guard effectiveWateringPolicy(for: item.treeID).mode == .remind else { return nil }
            return item.treeID
        }
        if !dueRemind.isEmpty { return dueRemind }
        return library.myTrees
            .filter { effectiveWateringPolicy(for: $0.id).mode == .remind }
            .map(\.id)
    }

    private func heatWatchEnabled(forLocationID locationID: UUID, among treeIDs: [UUID]) -> Bool {
        for treeID in treeIDs {
            guard let tree = library.tree(id: treeID), tree.locationID == locationID else { continue }
            if effectiveWateringPolicy(for: treeID).heatWatchEnabled {
                return true
            }
        }
        return false
    }

    private func effectiveWateringPolicy(for treeID: UUID) -> EffectiveWateringPolicy {
        guard let tree = library.tree(id: treeID) else { return .default }
        return TreeWateringPolicyResolver.effective(for: tree) { library.collection(id: $0) }
    }

    @ViewBuilder
    private func wateringWeatherSection(groups: [WateringLocationRiskGroup]) -> some View {
        if weather.state == .noGardenPosition {
            Section(header: careHeader("Weather")) {
                Text("Set a garden position in Settings → Gardens to show Heat watch and risks.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        } else if !groups.isEmpty {
            Section(header: careHeader("Weather")) {
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        if groups.count > 1 {
                            Text(group.locationName)
                                .font(FaloTypography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                        if group.heatWatchActive {
                            Label("Heat watch", systemImage: "sun.max.fill")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.statusAttention)
                        }
                        ForEach(group.risks, id: \.self) { risk in
                            Label(risk, systemImage: "exclamationmark.triangle.fill")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.statusAttention)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    .listRowBackground(BonsaiWorldColors.surface.opacity(0.55))
                }
            }
        }
    }

    // MARK: - Fertilizing

    private var fertilizingPage: some View {
        let due = library.careDueThisMonth(workTypeIDs: [CanonicalWorkTypeID.fertilizing])
        let recent = library.recentCareWork(workTypeID: CanonicalWorkTypeID.fertilizing)
        let bagDue = library.treesDueForFertilizerBags()
        let bagEnrolled = library.treesOnFertilizerBags().filter { !library.isFertilizerBagDue($0) }
        let advice = fertilizerAdvice
        return List {
                    Section {
                Text("Due now (act on Tasks / Work), Guidance (advice tool), Fertilizer bags (batch track).")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            careActionRow(
                addLabel: "Add Task…",
                registerLabel: "Register Fertilizing…",
                workTypeID: CanonicalWorkTypeID.fertilizing
            )
            dueSection(title: "Due now", items: due, empty: "No fertilizing due this month.")
            recentSection(title: "Recent Fertilizing", records: recent)
            fertilizingGuidanceSection(advice: advice)

            Section {
                Stepper(
                    value: $prefs.fertilizerBagsIntervalWeeks,
                    in: 1...26,
                    step: 1
                ) {
                    Text("Replace every \(prefs.fertilizerBagsIntervalWeeks) week\(prefs.fertilizerBagsIntervalWeeks == 1 ? "" : "s")")
                }
                Button("Add trees to bags…") {
                    bagEnrollSelection = []
                    bagEnrollPresented = true
                }
                .disabled(library.treesNotOnFertilizerBags().isEmpty)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)

                if !bagDue.isEmpty {
                    Button(bagDueSelection.count == bagDue.count ? "Deselect All" : "Select All") {
                        if bagDueSelection.count == bagDue.count {
                            bagDueSelection = []
                        } else {
                            bagDueSelection = Set(bagDue.map(\.id))
                        }
                    }
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    Button("Mark bags replaced") {
                        library.markFertilizerBagsReplaced(for: Array(bagDueSelection))
                        bagDueSelection = []
                    }
                    .disabled(bagDueSelection.isEmpty)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                        }
                    } header: {
                Text("Bags")
                    } footer: {
                Text("Place bags on several trees, then replace them together when due. Interval also lives in Settings → Care.")
                            .font(FaloTypography.caption)
                    }

            if bagDue.isEmpty, library.treesOnFertilizerBags().isEmpty {
                Section {
                    Text("No trees on fertilizer bags yet.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            } else if !bagDue.isEmpty {
                Section(header: careHeader("Bags due")) {
                    ForEach(bagDue) { tree in
                        bagDueRow(tree)
                    }
                }
            }

            if !bagEnrolled.isEmpty {
                Section(header: careHeader("On bags — next replace later")) {
                    ForEach(bagEnrolled) { tree in
                        bagEnrolledRow(tree)
                    }
                }
                    }
                }
                .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
            }

    private var fertilizerAdvice: FertilizerAdvice {
        fertilizerEngine.advice(
            for: FertilizerQuery(
                kind: fertilizerKind,
                stage: fertilizerStage,
                season: fertilizerSeason,
                growth: fertilizerGrowth,
                health: fertilizerHealth
            )
        )
    }

    private var matchedFertilizerCatalogRows: [(type: FertilizerType, inStock: Bool)] {
        let types = FertilizerCatalogMatcher.matchingTypes(
            from: library.orderedFertilizerTypes,
            category: fertilizerAdvice.category
        )
        var stockByCatalog: [UUID: Double] = [:]
        for item in library.orderedInventoryStock where item.kind == .fertilizer && item.quantity > 0 {
            guard let catalogID = item.catalogItemID else { continue }
            stockByCatalog[catalogID, default: 0] += item.quantity
        }
        return types.map { type in
            (type: type, inStock: (stockByCatalog[type.id] ?? 0) > 0)
        }
        .sorted { lhs, rhs in
            if lhs.inStock != rhs.inStock { return lhs.inStock && !rhs.inStock }
            return lhs.type.displayName.localizedCaseInsensitiveCompare(rhs.type.displayName) == .orderedAscending
        }
    }

    @ViewBuilder
    private func fertilizingGuidanceSection(advice: FertilizerAdvice) -> some View {
            Section {
            Text(FertilizerGuides.openingLine)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            Picker("Kind of tree", selection: $fertilizerKind) {
                ForEach(FertilizerKind.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            Picker("Stage", selection: $fertilizerStage) {
                ForEach(FertilizerStage.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            Picker("Health", selection: $fertilizerHealth) {
                ForEach(FertilizerHealth.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            Picker("Season", selection: $fertilizerSeason) {
                ForEach(FertilizerSeason.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            Picker("What the tree is doing", selection: $fertilizerGrowth) {
                ForEach(FertilizerGrowth.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            } header: {
                careHeader("Guidance")
            }

        Section(header: careHeader("Recommendation")) {
            Text(advice.summary)
                        .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            guidanceAdviceRow("Why", advice.explanation)
            guidanceAdviceRow("Goal", advice.goal)
            guidanceAdviceRow("Strength", advice.strength)
            guidanceAdviceRow("When", advice.whenToStart)
            guidanceAdviceRow("Fertilizer", advice.fertilizerLine)
            if let rhythm = advice.rhythm {
                guidanceAdviceRow("Rhythm", rhythm)
            }
            guidanceAdviceRow("Seaweed", advice.seaweed)
            guidanceAdviceRow("Humic & micronutrients", advice.humic)
            guidanceAdviceRow("Caution", advice.caution)

            Text(FertilizerAdvice.followTheLabel)
                .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                .padding(.top, FaloSpacing.xSmall)

            Button("Open Fertilizer Guides") {
                appendMobileRoute(.fertilizerGuides)
            }
            .font(FaloTypography.caption)
            .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
        }

        Section {
            if advice.category == .none {
                Text("No fertilizer recommended for this guidance.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else if matchedFertilizerCatalogRows.isEmpty {
                Text("No matching Fertilizer Types. Add products in Settings → Reference Data → Fertilizer Types.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                Text("In stock first. Tap to Register Fertilizing.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                ForEach(matchedFertilizerCatalogRows, id: \.type.id) { row in
                        Button {
                        registerWorkTypeID = CanonicalWorkTypeID.fertilizing
                        registerTreeID = nil
                        isRegisterPresented = true
                        } label: {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.type.displayName)
                                .font(FaloTypography.caption)
                                    .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer(minLength: 0)
                            Text(row.inStock ? "In stock" : "Not in stock")
                                .font(FaloTypography.caption)
                                .foregroundStyle(
                                    row.inStock
                                        ? BonsaiWorldColors.statusAttention
                                        : BonsaiWorldColors.textSecondary
                                )
                        }
                    }
                    }
                }
            } header: {
            Text("Fertilizer Types")
        }
    }

    private func guidanceAdviceRow(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Text(body)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }

    // MARK: - Placement / Health / Seasonal

    private var placementPage: some View {
        let missing = library.myTrees.filter { library.location(id: $0.locationID) == nil }
        let gaps = library.placementGapTrees()
        let selectedWinterIDs = gaps
            .filter { placementSelection.contains($0.id) && $0.seasonPlacement == .summer }
            .map(\.id)
        let selectedSummerIDs = gaps
            .filter { placementSelection.contains($0.id) && $0.seasonPlacement == .winter }
            .map(\.id)
        let recent = library.recentCareWork(
            workTypeIDs: Set([
                CanonicalWorkTypeID.id(n: 27),
                CanonicalWorkTypeID.id(n: 28),
                CanonicalWorkTypeID.id(n: 29)
            ])
        )
        return List {
            Section {
                Text("Placement gaps during Winter/Spring Care, plus trees missing a Location.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            careActionRow(
                addLabel: "Add Task…",
                registerLabel: "Register Placement Work…",
                workTypeID: CanonicalWorkTypeID.id(n: 28)
            )
            Section(header: careHeader("Missing Location")) {
                if missing.isEmpty {
                    Text("Every tree in care has a Location.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(missing) { tree in
                        treeOpenRow(tree)
                    }
                }
            }
            if !gaps.isEmpty {
                Section {
                    Button(placementSelection.count == gaps.count ? "Deselect All" : "Select All") {
                        if placementSelection.count == gaps.count {
                            placementSelection = []
                        } else {
                            placementSelection = Set(gaps.map(\.id))
                        }
                    }
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    Button(
                        selectedWinterIDs.isEmpty
                            ? "Set Season to Winter for selected"
                            : "Set Season to Winter for selected (\(selectedWinterIDs.count))"
                    ) {
                        library.setSeasonPlacement(.winter, for: selectedWinterIDs)
                        placementStatusMessage =
                            "Set Season to Winter for \(selectedWinterIDs.count) tree\(selectedWinterIDs.count == 1 ? "" : "s")."
                        placementSelection = []
                    }
                    .disabled(selectedWinterIDs.isEmpty)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    Button(
                        selectedSummerIDs.isEmpty
                            ? "Set Season to Summer for selected"
                            : "Set Season to Summer for selected (\(selectedSummerIDs.count))"
                    ) {
                        library.setSeasonPlacement(.summer, for: selectedSummerIDs)
                        placementStatusMessage =
                            "Set Season to Summer for \(selectedSummerIDs.count) tree\(selectedSummerIDs.count == 1 ? "" : "s")."
                        placementSelection = []
                    }
                    .disabled(selectedSummerIDs.isEmpty)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    if let placementStatusMessage {
                        Text(placementStatusMessage)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
            }
            Section(header: careHeader("Placement gaps")) {
                if gaps.isEmpty {
                    Text("No seasonal placement gaps right now.")
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(gaps) { tree in
                        checklistTreeRow(tree, selected: $placementSelection, caption: placementCaption(tree))
                    }
                }
            }
            recentSection(title: "Recent Placement Work", records: recent)
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .onChange(of: gaps.map(\.id)) { _, validIDs in
            placementSelection = placementSelection.intersection(Set(validIDs))
        }
    }

    private var healthPage: some View {
        let attention = library.treesNeedingAttention
        let due = library.careDueThisMonth(workTypeIDs: DemoLibrary.careHealthWorkTypeIDs)
        let recent = library.recentCareWork(workTypeIDs: DemoLibrary.careHealthWorkTypeIDs)
        return List {
            Section {
                Text("Health status and Health Tasks through this month.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            careActionRow(
                addLabel: "Add Task…",
                registerLabel: "Register Health Work…",
                workTypeID: CanonicalWorkTypeID.id(n: 18)
            )
            Section {
                if attention.isEmpty {
                    Text("Nothing needs attention.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(attention) { tree in
                        healthRow(tree)
                    }
                }
            } header: {
                careHeader("Needs Attention")
            }
            dueSection(title: "Health Tasks Due", items: due, empty: "No health tasks due this month.")
            recentSection(title: "Recent Health Work", records: recent)
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    private var seasonalPage: some View {
        let byType = library.careDueThisMonth(workTypeIDs: DemoLibrary.careSeasonalWorkTypeIDs)
        let byKind = library.careDueThisMonth(systemKinds: DemoLibrary.careSeasonalSystemKinds)
        let due = library.careDueThisMonth(workTypeIDs: DemoLibrary.careSeasonalWorkTypeIDs)
        // Merge kind-based into display via byKind ids already in pending
        let merged = {
            var seen = Set<String>()
            return (byType + byKind).filter { seen.insert($0.id).inserted }
        }()
        let recent = library.recentCareWork(workTypeIDs: DemoLibrary.careSeasonalWorkTypeIDs)
        return List {
            Section {
                Text("Seasonal Tasks from Tasks (system kinds and seasonal Work Types). No separate season recommender.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            careActionRow(
                addLabel: "Add Task…",
                registerLabel: "Register Seasonal Work…",
                workTypeID: CanonicalWorkTypeID.pinching
            )
            dueSection(
                title: "Seasonal Tasks Due",
                items: merged.isEmpty ? due : merged,
                empty: "No seasonal care due this month."
            )
            recentSection(title: "Recent Seasonal Work", records: recent)
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    // MARK: - Winter / Spring

    private var winterPage: some View {
        let snapshot = weather.snapshot
        let winterActive = library.isWinterCareSeasonActive(snapshot: snapshot)
        let pending = library.treesPendingWinterStep(winterStep, snapshot: snapshot)
        let taskItems = library.careDueThisMonth(systemKinds: [.winterCare])
        let frostGroups = winterFrostAdviceGroups
        return List {
            Section {
                Text(winterStatusLine(active: winterActive))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            winterFrostAdviceSection(groups: frostGroups)
            dueSection(title: "Winter Care Tasks", items: taskItems, empty: "No Winter Care system task.")
            Section {
                Picker("Step", selection: $winterStep) {
                    ForEach(WinterCareStep.allCases) { step in
                        Text(step.title).tag(step)
                    }
                }
                Text(winterStep.help)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if !pending.isEmpty {
                    Button(winterSelection.count == pending.count ? "Deselect All" : "Select All") {
                        if winterSelection.count == pending.count {
                            winterSelection = []
                        } else {
                            winterSelection = Set(pending.map(\.id))
                        }
                    }
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    Button("Mark Step Done") {
                        library.completeWinterCareStep(winterStep, for: Array(winterSelection))
                        winterSelection = []
                    }
                    .disabled(winterSelection.isEmpty)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                }
            } header: {
                careHeader("Checklist")
            }
            Section(header: careHeader(winterStep.title)) {
                if pending.isEmpty {
                    Text(
                        winterActive
                            ? "No trees pending this step."
                            : "Season not active."
                    )
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(pending) { tree in
                        checklistTreeRow(tree, selected: $winterSelection)
                    }
                }
            }
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .task {
            let garden = library.defaultGarden
            await weather.refreshIfNeeded(
                latitude: garden?.latitude,
                longitude: garden?.longitude
            )
            library.refreshWeatherAlertsNotification(using: weather)
        }
    }

    private struct WinterLocationAdviceGroup: Identifiable {
        var id: UUID
        var locationName: String
        var lines: [String]
    }

    /// Mac CareWinterView.winterAdviceGroups — default Garden weather only.
    private var winterFrostAdviceGroups: [WinterLocationAdviceGroup] {
        guard let snapshot = weather.snapshot,
              let defaultGardenID = library.defaultGarden?.id
        else { return [] }

        var locationIDs: [UUID] = []
        var seen = Set<UUID>()
        for tree in library.myTrees where seen.insert(tree.locationID).inserted {
            locationIDs.append(tree.locationID)
        }

        var groups: [WinterLocationAdviceGroup] = []
        for locationID in locationIDs {
            guard let location = library.location(id: locationID),
                  location.gardenID == defaultGardenID
            else { continue }
            let advice = winterEngine.advice(
                environment: location.environment,
                snapshot: snapshot
            )
            guard advice.hasContent else { continue }
            groups.append(
                WinterLocationAdviceGroup(
                    id: location.id,
                    locationName: location.name,
                    lines: advice.lines
                )
            )
        }
        return groups
    }

    private func winterStatusLine(active: Bool) -> String {
        if active {
            if library.isWinterFrostRisk(snapshot: weather.snapshot),
               !library.hasReachedWinterReminderDate() {
                return "Winter Care is active — frost risk in the forecast. Complete checklist steps per tree."
            }
            return "Winter Care is active — seasonal trees still on Summer placement."
        }
        let frost = prefs.temperatureUnit.formatted(celsius: prefs.winterCareFrostCelsius)
        let month = prefs.winterCareReminderMonth
        let day = prefs.winterCareReminderDay
        var components = DateComponents()
        components.month = month
        components.day = day
        components.year = 2000
        let reminder: String
        if let date = Calendar.current.date(from: components) {
            reminder = date.formatted(.dateTime.month(.abbreviated).day())
        } else {
            reminder = "\(month)/\(day)"
        }
        return "Starts \(reminder), or when the night low reaches \(frost)."
    }

    @ViewBuilder
    private func winterFrostAdviceSection(groups: [WinterLocationAdviceGroup]) -> some View {
        if weather.state == .noGardenPosition {
            Section(header: careHeader("Frost Advice")) {
                Text("Set a garden position in Settings → Gardens to show frost advice.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        } else if !groups.isEmpty {
            Section(header: careHeader("Frost Advice")) {
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        if groups.count > 1 {
                            Text(group.locationName)
                                .font(FaloTypography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                        ForEach(group.lines, id: \.self) { line in
                            Label(line, systemImage: "exclamationmark.triangle.fill")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.statusAttention)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    .listRowBackground(BonsaiWorldColors.surface.opacity(0.55))
                }
            }
        }
    }

    private var springPage: some View {
        let pending = library.treesNeedingSpringCareChecklist()
        let taskItems = library.careDueThisMonth(systemKinds: [.springCare, .greenhouseSpringCheck])
        let greenhouseActive = library.isGreenhouseSpringCheckActive()
        let pendingGreenhouses = library.locationsNeedingGreenhouseSpringCheck()
        return List {
            Section {
                Text(
                    library.isSpringCareSeasonActive()
                        ? "Spring Care is active (date only). Move seasonal trees to summer placement."
                        : "Spring Care is idle until the reminder date in Settings → Care."
                )
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            dueSection(title: "Spring Care Tasks", items: taskItems, empty: "No Spring Care system task.")
            Section {
                Text(SpringCareStep.moveToSummerPlacement.help)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if !pending.isEmpty {
                    Button(springSelection.count == pending.count ? "Deselect All" : "Select All") {
                        if springSelection.count == pending.count {
                            springSelection = []
                        } else {
                            springSelection = Set(pending.map(\.id))
                        }
                    }
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    Button("Mark Step Done") {
                        library.completeSpringCareStep(.moveToSummerPlacement, for: Array(springSelection))
                        springSelection = []
                    }
                    .disabled(springSelection.isEmpty)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                }
            } header: {
                Text(SpringCareStep.moveToSummerPlacement.title)
            }
            Section {
                if pending.isEmpty {
                    Text(
                        library.isSpringCareSeasonActive()
                            ? "No trees pending this step."
                            : "Season not active."
                    )
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(pending) { tree in
                        checklistTreeRow(tree, selected: $springSelection)
                    }
                }
            }

            Section {
                Text("For Locations set to Greenhouse, Cold Greenhouse, or Polytunnel. Date only — check heat and unlock vents.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if !greenhouseActive {
                    Text("Starts on \(greenhouseReminderLabel) (Settings → Care). Set Location Setting when editing a Location.")
                                    .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else if pendingGreenhouses.isEmpty {
                    Text("All greenhouse locations checked for this spring.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    Button(
                        greenhouseSelection.count == pendingGreenhouses.count
                            ? "Deselect All"
                            : "Select All"
                    ) {
                        if greenhouseSelection.count == pendingGreenhouses.count {
                            greenhouseSelection = []
                        } else {
                            greenhouseSelection = Set(pendingGreenhouses.map(\.id))
                        }
                    }
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                    Button("Mark Checked for Selected") {
                        library.completeGreenhouseSpringCheck(for: Array(greenhouseSelection))
                        greenhouseSelection = []
                    }
                    .disabled(greenhouseSelection.isEmpty)
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                }
            } header: {
                careHeader(DemoLibrary.greenhouseSpringCheckTaskTitle)
            }

            if greenhouseActive, !pendingGreenhouses.isEmpty {
                Section(header: careHeader("Pending greenhouses")) {
                    ForEach(pendingGreenhouses) { location in
                        greenhouseLocationRow(location)
                    }
                }
            }
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .task {
            library.syncGreenhouseSpringCheckTask()
        }
    }

    private var greenhouseReminderLabel: String {
        var components = DateComponents()
        components.month = prefs.greenhouseSpringReminderMonth
        components.day = prefs.greenhouseSpringReminderDay
        components.year = 2000
        if let date = Calendar.current.date(from: components) {
            return date.formatted(.dateTime.month(.abbreviated).day())
        }
        return "\(prefs.greenhouseSpringReminderMonth)/\(prefs.greenhouseSpringReminderDay)"
    }

    private func greenhouseLocationRow(_ location: Location) -> some View {
        let isSelected = greenhouseSelection.contains(location.id)
        return Button {
            if isSelected {
                greenhouseSelection.remove(location.id)
            } else {
                greenhouseSelection.insert(location.id)
            }
        } label: {
            HStack(spacing: FaloSpacing.medium) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(
                        isSelected ? BonsaiWorldColors.accent : BonsaiWorldColors.textTertiary
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(location.name)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(location.environment.setting?.title ?? "Greenhouse")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(BonsaiWorldColors.surface.opacity(0.55))
    }

    // MARK: - Shared page builders

    private func standardWorkPage(
        workTypeID: UUID,
        due: [DemoLibrary.MobileTaskItem],
        emptyDue: String,
        help: String
    ) -> some View {
        let recent = library.recentCareWork(workTypeID: workTypeID)
        return List {
            Section {
                Text(help)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            careActionRow(
                addLabel: "Add Task…",
                registerLabel: "Register…",
                workTypeID: workTypeID
            )
            dueSection(title: "Due now", items: due, empty: emptyDue)
            recentSection(title: "Recent", records: recent)
        }
        .font(FaloTypography.caption)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    @ViewBuilder
    private func careActionRow(
        addLabel: String,
        registerLabel: String,
        workTypeID: UUID,
        @ViewBuilder extra: () -> some View = { EmptyView() }
    ) -> some View {
        Section {
            Button(addLabel) {
                addTaskWorkTypeID = workTypeID
                isAddTaskPresented = true
            }
            .font(FaloTypography.caption)
            .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            Button(registerLabel) {
                registerWorkTypeID = workTypeID
                registerTreeID = nil
                isRegisterPresented = true
            }
            .font(FaloTypography.caption)
            .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            extra()
        }
    }

    private func careHeader(_ title: String) -> some View {
        Text(title)
            .font(FaloCardTypography.sectionTitle)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
            .textCase(nil)
    }

    private func dueSection(
        title: String,
        items: [DemoLibrary.MobileTaskItem],
        empty: String
    ) -> some View {
        Section {
            if items.isEmpty {
                Text(empty)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(items) { item in
                    careRow(item)
                }
            }
        } header: {
            careHeader(title)
        }
    }

    private func recentSection(title: String, records: [WorkRecord]) -> some View {
        Section {
            if records.isEmpty {
                Text("No recent work.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            } else {
                ForEach(records) { record in
                    recentRow(record)
                }
            }
        } header: {
            careHeader(title)
        }
    }

    // MARK: - Rows

    @ViewBuilder
    private func careRow(_ item: DemoLibrary.MobileTaskItem) -> some View {
        let treeTitle = library.tree(id: item.treeID).map(MobileTreePresentation.title(for:)) ?? "Tree"
        let typeName = CanonicalWorkTypeID.name(for: item.workTypeID)
        let dueCaption = dueCaption(for: item.dueDate)
        let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)

        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(title.isEmpty ? typeName : title)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(treeTitle)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                Text("\(typeName) · \(dueCaption)")
                    .font(FaloTypography.caption)
                    .foregroundStyle(
                        dueCaption == "Overdue"
                            ? BonsaiWorldColors.statusAttention
                            : BonsaiWorldColors.textTertiary
                    )
            }
            HStack(spacing: FaloSpacing.large) {
                Button("Register") {
                    registerWorkTypeID = item.workTypeID
                    registerTreeID = item.treeID
                    if item.isInstant {
                        _ = library.completeOccurrenceInstantly(item)
                    } else {
                        workSheet = CareWorkSheetRequest(
                            id: item.id,
                            treeID: item.treeID,
                            workTypeID: item.workTypeID,
                            completingTaskID: item.careTaskID,
                            completingScheduleID: item.scheduleID
                        )
                    }
                }
                .font(FaloTypography.caption)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            Button("Open Tree") {
                openMobileTree(item.treeID)
            }
            .font(FaloTypography.caption)
            .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .listRowBackground(BonsaiWorldColors.surface)
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button("Postpone…") { postponeItem = item }
            .tint(BonsaiWorldColors.statusAttention)
            Button("Open Tree") { openMobileTree(item.treeID) }
            .tint(BonsaiWorldColors.accent)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("Complete") { complete(item) }
            .tint(BonsaiWorldColors.accent)
        }
    }

    private func recentRow(_ record: WorkRecord) -> some View {
        let treeTitle = record.treeIDs.first.flatMap { library.tree(id: $0) }
            .map(MobileTreePresentation.title(for:)) ?? "Tree"
        return VStack(alignment: .leading, spacing: 2) {
            Text(CanonicalWorkTypeID.name(for: record.workTypeID))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text("\(treeTitle) · \(record.performedAt.formatted(date: .abbreviated, time: .omitted))")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func treeOpenRow(_ tree: Tree, caption: String? = nil) -> some View {
        Button {
            openMobileTree(tree.id)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(MobileTreePresentation.title(for: tree))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                if let caption {
                    Text(caption)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func healthRow(_ tree: Tree) -> some View {
        HStack {
            Button {
                openMobileTree(tree.id)
            } label: {
                Text(MobileTreePresentation.title(for: tree))
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            Spacer()
            MobileHealthBadge(status: tree.healthStatus)
            Menu("Set Status") {
                ForEach(TreeHealthStatus.allCases, id: \.self) { status in
                    Button(status.title) {
                        library.setTreeHealthStatus(status, for: tree.id)
                    }
                }
            }
            .font(FaloTypography.caption)
            .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func bagDueRow(_ tree: Tree) -> some View {
        HStack {
            Button {
                if bagDueSelection.contains(tree.id) {
                    bagDueSelection.remove(tree.id)
                } else {
                    bagDueSelection.insert(tree.id)
                }
            } label: {
                Image(systemName: bagDueSelection.contains(tree.id) ? "checkmark.circle.fill" : "circle")
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            }
            .buttonStyle(.plain)
            Button {
                openMobileTree(tree.id)
            } label: {
                Text(MobileTreePresentation.title(for: tree))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            Spacer()
            Button("Stop") {
                library.stopFertilizerBags(on: [tree.id])
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.statusAttention)
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func bagEnrolledRow(_ tree: Tree) -> some View {
        HStack {
            Button {
                openMobileTree(tree.id)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(MobileTreePresentation.title(for: tree))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if let next = library.nextFertilizerBagReplaceDate(for: tree) {
                        Text("Next \(next.formatted(date: .abbreviated, time: .omitted))")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
            }
            Spacer()
            Button("Stop") {
                library.stopFertilizerBags(on: [tree.id])
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.statusAttention)
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func checklistTreeRow(
        _ tree: Tree,
        selected: Binding<Set<UUID>>,
        caption: String? = nil
    ) -> some View {
        HStack {
            Button {
                var set = selected.wrappedValue
                if set.contains(tree.id) {
                    set.remove(tree.id)
                } else {
                    set.insert(tree.id)
                }
                selected.wrappedValue = set
            } label: {
                Image(systemName: selected.wrappedValue.contains(tree.id) ? "checkmark.circle.fill" : "circle")
                    .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            }
            .buttonStyle(.plain)
            Button {
                openMobileTree(tree.id)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(MobileTreePresentation.title(for: tree))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if let caption {
                        Text(caption)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
            }
        }
        .listRowBackground(BonsaiWorldColors.surface)
    }

    private func placementCaption(_ tree: Tree) -> String {
        switch tree.seasonPlacement {
        case .summer: "Still on summer placement — Winter Care"
        case .winter: "Still on winter placement — Spring Care"
        }
    }

    private func dueCaption(for date: Date) -> String {
        let calendar = Calendar.current
        let dueDay = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: .now)
        if dueDay < today { return "Overdue" }
        if dueDay == today { return "Today" }
        return date.formatted(date: .abbreviated, time: .omitted)
    }

    private func complete(_ item: DemoLibrary.MobileTaskItem) {
        if item.isInstant {
            _ = library.completeOccurrenceInstantly(item)
            return
        }
        workSheet = CareWorkSheetRequest(
            id: item.id,
            treeID: item.treeID,
            workTypeID: item.workTypeID,
            completingTaskID: item.careTaskID,
            completingScheduleID: item.scheduleID
        )
    }
}

// MARK: - Register Work (pick tree)

private struct MobileCareRegisterWorkSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let workTypeID: UUID
    var preselectedTreeID: UUID? = nil

    @State private var treeID: UUID?
    @State private var showLog = false

    private var trees: [Tree] {
        library.myTrees.sorted {
            MobileTreePresentation.title(for: $0)
                .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Tree", selection: $treeID) {
                    Text("Select Tree").tag(Optional<UUID>.none)
                    ForEach(trees) { tree in
                        Text(MobileTreePresentation.title(for: tree)).tag(Optional(tree.id))
                    }
                }
            }
            .navigationTitle("Register Work")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Continue") { showLog = true }
                        .disabled(treeID == nil)
                }
            }
            .onAppear {
                if treeID == nil {
                    treeID = preselectedTreeID ?? trees.first?.id
                }
            }
            .sheet(isPresented: $showLog) {
                if let treeID {
                    AddWorkLogView(treeID: treeID, initialWorkTypeID: workTypeID)
                }
            }
        }
    }
}

// MARK: - Bags enroll

private struct MobileCareBagEnrollSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @Binding var selection: Set<UUID>
    var onConfirm: () -> Void

    private var candidates: [Tree] { library.treesNotOnFertilizerBags() }

    var body: some View {
        NavigationStack {
            List {
                ForEach(candidates) { tree in
                    Button {
                        if selection.contains(tree.id) {
                            selection.remove(tree.id)
                        } else {
                            selection.insert(tree.id)
                        }
                    } label: {
                        HStack {
                            Image(systemName: selection.contains(tree.id) ? "checkmark.circle.fill" : "circle")
                                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                            Text(MobileTreePresentation.title(for: tree))
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                    }
                }
            }
            .navigationTitle("Add trees to bags")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start Bags") { onConfirm() }
                        .disabled(selection.isEmpty)
                }
            }
        }
    }
}

private struct CarePageNavigationTitle: ViewModifier {
    var isShown: Bool

    func body(content: Content) -> some View {
        if isShown {
            content
                .navigationTitle("Care")
                .navigationBarTitleDisplayMode(.inline)
        } else {
            content
        }
    }
}

#Preview {
    NavigationStack {
        MobileCareWorkspaceView()
    }
    .environment(DemoLibrary.preview)
}
