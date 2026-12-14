//
//  MobileRootView.swift
//  Bonsai World
//

import SwiftUI
import UIKit

/// Presentation routes for iOS NavigationStacks. Not a domain model.
enum MobileRoute: Hashable {
    case myTrees
    case tasks
    case yamadori
    case yamadoriTrip(UUID)
    case yamadoriFind(UUID)
    case projects
    case treeProject(UUID)
    case seeds
    case seedBatch(UUID)
    case propagation
    case nurseryPropagationList(NurseryPropagationKind)
    case nurseryPropagationProject(UUID)
    case soil
    case soilStock(UUID)
    case soilMixes
    case soilMix(UUID)
    case inventory(lowOnly: Bool)
    case inventoryKind(InventoryStockKind)
    case inventoryItem(UUID)
    case economy
    case pots
    case pot(UUID)
    case gardens
    case garden(UUID)
    case editGarden(UUID)
    case locations
    case location(UUID)
    case editLocation(UUID)
    case greenhouses
    case greenhouse(UUID)
    case collections
    case collection(UUID)
    case tree(UUID)
    /// Tree Shaping workbook (Mac: open tree on Shaping segment).
    case treeShaping(UUID)
    case editTree(UUID)
    case handbook
    case handbookChapter(BonsaiHandbookChapter)
    case handbookLesson(BonsaiHandbookChapter, String)
    case speciesLibrary
    case speciesProfile(UUID)
    case fertilizerGuides
    case seedStratification
    case alerts
    case seasonalAlert(String)
    case seasonalAlertsSettings
    case care
    case carePage(MobileCarePage)
    case careCalendar
    case careCalendarEntry(String)
    case knowledgeShelf(MobileKnowledgeShelf)
    case library
    case images
    /// Images hub focused on one tree (Mac “Photos for …”).
    case imagesForTree(UUID)
    case work
    /// Knowledge → BonsAI. Nil asks a general question. A tree id attaches that tree.
    case bonsai(UUID?)
}

enum MobileRootTab: Hashable {
    case home
    case bonsai
    case tasks
    case search
    case more

    /// Matches the `TabView` child order in `MobileRootView`.
    init?(tabBarIndex: Int) {
        switch tabBarIndex {
        case 0: self = .home
        case 1: self = .bonsai
        case 2: self = .tasks
        case 3: self = .search
        case 4: self = .more
        default: return nil
        }
    }

    fileprivate var helperRootTitle: String {
        switch self {
        case .home: "Home"
        case .bonsai: "Home"
        case .tasks: "Tasks"
        case .search: "Search"
        case .more: "More"
        }
    }
}

struct MobileRootView: View {
    @Environment(DemoLibrary.self) private var library
    @State private var selectedTab: MobileRootTab = .home
    @State private var homePath: [MobileRoute] = []
    @State private var tasksPath: [MobileRoute] = []
    @State private var searchPath: [MobileRoute] = []
    @State private var morePath: [MobileRoute] = []
    @State private var isHelperPresented = false
    @State private var isShowingSettings = false
    @State private var telldusService = TelldusService()
    @State private var rainPointService = RainPointService()

    var body: some View {
        TabView(selection: tabSelection) {
            NavigationStack(path: $homePath) {
                MobileHomeView()
                    .font(FaloTypography.caption)
                    .navigationDestination(for: MobileRoute.self) { route in
                        mobileDestination(route, path: $homePath)
                            .font(FaloTypography.caption)
                    }
            }
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(MobileRootTab.home)

            NavigationStack {
                BonsaiWorldColors.canvas
                    .ignoresSafeArea()
            }
            .tabItem { Label("BonsAI", systemImage: BonsAIHelperGlyph.systemName) }
            .accessibilityLabel("Ask BonsAI")
            .tag(MobileRootTab.bonsai)

            NavigationStack(path: $tasksPath) {
                TaskListView()
                    .font(FaloTypography.caption)
                    .navigationDestination(for: MobileRoute.self) { route in
                        mobileDestination(route, path: $tasksPath)
                            .font(FaloTypography.caption)
                    }
            }
            .tabItem { Label("Tasks", systemImage: "checklist") }
            .badge(tasksBadgeCount)
            .accessibilityValue(tasksBadgeCount > 0 ? "\(tasksBadgeCount) overdue" : "None overdue")
            .tag(MobileRootTab.tasks)

            NavigationStack(path: $searchPath) {
                MobileSearchView(showsCloseButton: false) { route in
                    appendRoute(route)
                }
                .font(FaloTypography.caption)
                .navigationDestination(for: MobileRoute.self) { route in
                    mobileDestination(route, path: $searchPath)
                        .font(FaloTypography.caption)
                }
            }
            .tabItem { Label("Search", systemImage: "magnifyingglass") }
            .tag(MobileRootTab.search)

            NavigationStack(path: $morePath) {
                MobileMoreView {
                    isShowingSettings = true
                }
                .font(FaloTypography.caption)
                .navigationDestination(for: MobileRoute.self) { route in
                    mobileDestination(route, path: $morePath)
                        .font(FaloTypography.caption)
                }
            }
            .tabItem { Label("More", systemImage: "ellipsis.circle") }
            .tag(MobileRootTab.more)
        }
        .background {
            MobileTabBarReselect { index in
                guard let tab = MobileRootTab(tabBarIndex: index) else { return }
                popToRoot(tab)
            }
        }
        .tint(BonsaiWorldColors.accent)
        .font(FaloTypography.caption)
        .preferredColorScheme(.light)
        .toolbarColorScheme(.light, for: .navigationBar)
        .environment(telldusService)
        .environment(rainPointService)
        .onAppear {
            telldusService.startAutoRefresh()
            rainPointService.startAutoRefresh()
        }
        .onDisappear {
            telldusService.stopAutoRefresh()
            rainPointService.stopAutoRefresh()
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let saveError = library.lastSaveError {
                HStack(alignment: .top, spacing: FaloSpacing.small) {
                    Text(saveError)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.statusAttention)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("OK") {
                        library.dismissLastSaveError()
                    }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                }
                .padding(.horizontal, FaloSpacing.medium)
                .padding(.vertical, FaloSpacing.small)
                .background(BonsaiWorldColors.surface)
            }
        }
        .environment(\.appendMobileRoute, appendRoute)
        .environment(\.openMobileTree, openTree)
        .environment(\.openMobileSearch, openSearchTab)
        .sheet(isPresented: $isHelperPresented) {
            MobileBonsAIHelperButton(
                pageTitle: currentHelperPageTitle,
                treeID: currentHelperTreeID,
                isPresented: $isHelperPresented
            )
            .environment(library)
            .environment(telldusService)
            .environment(rainPointService)
            .environment(\.appendMobileRoute, appendRoute)
        }
        .sheet(isPresented: $isShowingSettings) {
            MobileSettingsView()
                .font(FaloTypography.caption)
                .environment(library)
                .environment(\.openMobileSearch) {
                    isShowingSettings = false
                    openSearchTab()
                }
        }
        .onAppear {
            guard ProcessInfo.processInfo.arguments.contains("-BonsaiAskTypingProbe") else { return }
            selectedTab = .home
            homePath = [.bonsai(nil)]
        }
    }

    private var tasksBadgeCount: Int {
        library.pendingTasks(due: .overdue).count
    }

    /// BonsAI tab opens the helper sheet and stays on the current screen.
    private var tabSelection: Binding<MobileRootTab> {
        Binding(
            get: { selectedTab },
            set: { newValue in
                if newValue == .bonsai {
                    isHelperPresented = true
                } else {
                    selectedTab = newValue
                }
            }
        )
    }

    private var currentHelperTreeID: UUID? {
        helperTreeID(for: path(for: selectedTab))
    }

    private var currentHelperPageTitle: String {
        helperPageTitle(for: path(for: selectedTab), root: selectedTab.helperRootTitle)
    }

    private func path(for tab: MobileRootTab) -> [MobileRoute] {
        switch tab {
        case .home: homePath
        case .bonsai: homePath
        case .tasks: tasksPath
        case .search: searchPath
        case .more: morePath
        }
    }

    private func helperTreeID(for path: [MobileRoute]) -> UUID? {
        guard let last = path.last else { return nil }
        switch last {
        case .tree(let id), .treeShaping(let id), .editTree(let id), .imagesForTree(let id):
            return id
        case .bonsai(let id):
            return id
        default:
            return nil
        }
    }

    private func helperPageTitle(for path: [MobileRoute], root: String) -> String {
        guard let last = path.last else { return root }
        switch last {
        case .tree(let id), .editTree(let id):
            if let tree = library.tree(id: id) {
                return MobileTreePresentation.title(for: tree)
            }
            return root
        case .treeShaping:
            return "Shaping"
        case .myTrees:
            return "Trees"
        case .collections, .collection:
            return "Collections"
        case .yamadori, .yamadoriTrip, .yamadoriFind:
            return "Yamadori"
        case .pots, .pot:
            return "Pots"
        case .care, .carePage, .careCalendar, .careCalendarEntry:
            return "Care"
        case .tasks:
            return "Tasks"
        case .bonsai:
            return "BonsAI"
        default:
            return root
        }
    }

    /// A second tap on the current tab leaves Handbook, a lesson, or any other pushed screen.
    private func popToRoot(_ tab: MobileRootTab) {
        if tab == .bonsai {
            isHelperPresented = true
            return
        }
        withAnimation {
            switch tab {
            case .home: homePath = []
            case .bonsai: break
            case .tasks: tasksPath = []
            case .search: searchPath = []
            case .more: morePath = []
            }
        }
    }

    private func openSearchTab() {
        selectedTab = .search
        searchPath = []
    }

    private func openTree(_ treeID: UUID) {
        let route = MobileRoute.tree(treeID)
        switch selectedTab {
        case .home:
            if homePath.last != route { homePath.append(route) }
        case .tasks:
            if tasksPath.last != route { tasksPath.append(route) }
        case .search:
            if searchPath.last != route { searchPath.append(route) }
        case .more:
            if morePath.last != route { morePath.append(route) }
        case .bonsai:
            selectedTab = .home
            if homePath.last != route { homePath.append(route) }
        }
    }

    private func appendRoute(_ route: MobileRoute) {
        switch route {
        case .tree(let id):
            openTree(id)
        case .myTrees:
            if selectedTab == .home {
                if homePath.last != .myTrees { homePath.append(.myTrees) }
            } else {
                selectedTab = .more
                morePath = [.myTrees]
            }
        case .tasks:
            selectedTab = .tasks
            tasksPath = []
        case .care:
            selectedTab = .more
            morePath = [.care]
        case .carePage:
            selectedTab = .more
            morePath = [.care, route]
        case .editTree(let id):
            openTree(id)
            appendOnCurrentTab(.editTree(id))
        default:
            appendOnCurrentTab(route)
        }
    }

    private func appendOnCurrentTab(_ route: MobileRoute) {
        switch selectedTab {
        case .home:
            homePath.append(route)
        case .bonsai:
            homePath.append(route)
        case .tasks:
            tasksPath.append(route)
        case .search:
            searchPath.append(route)
        case .more:
            morePath.append(route)
        }
    }

    @ViewBuilder
    private func mobileDestination(_ route: MobileRoute, path: Binding<[MobileRoute]>) -> some View {
        switch route {
        case .myTrees:
            TreeListView(showsBackButton: true)
        case .tasks:
            TaskListView()
        case .yamadori:
            YamadoriListView { tripID in
                path.wrappedValue.append(.yamadoriTrip(tripID))
            }
        case .yamadoriTrip(let tripID):
            YamadoriTripProfileView(tripID: tripID) { findID in
                path.wrappedValue.append(.yamadoriFind(findID))
            }
        case .yamadoriFind(let findID):
            YamadoriFindProfileView(findID: findID) { treeID in
                openTree(treeID)
            }
        case .projects:
            TreeProjectListView { projectID in
                path.wrappedValue.append(.treeProject(projectID))
            }
        case .treeProject(let projectID):
            TreeProjectProfileView(projectID: projectID)
        case .seeds:
            SeedBatchListView { batchID in
                path.wrappedValue.append(.seedBatch(batchID))
            }
        case .seedBatch(let batchID):
            SeedBatchProfileView(batchID: batchID)
        case .propagation:
            PropagationHubView()
        case .nurseryPropagationList(let kind):
            NurseryPropagationListView(kind: kind) { projectID in
                path.wrappedValue.append(.nurseryPropagationProject(projectID))
            }
        case .nurseryPropagationProject(let projectID):
            NurseryPropagationProfileView(projectID: projectID)
        case .soil:
            SoilStockListView { itemID in
                path.wrappedValue.append(.soilStock(itemID))
            }
        case .soilStock(let itemID):
            SoilStockProfileView(itemID: itemID)
        case .soilMixes:
            SoilMixListView(title: "Soil Mixes") { mixID in
                path.wrappedValue.append(.soilMix(mixID))
            }
        case .soilMix(let mixID):
            SoilMixProfileView(mixID: mixID)
        case .inventory(let lowOnly):
            InventoryListView(initialLowOnly: lowOnly) { itemID in
                path.wrappedValue.append(.inventoryItem(itemID))
            }
        case .inventoryKind(let kind):
            InventoryListView(initialKind: kind) { itemID in
                path.wrappedValue.append(.inventoryItem(itemID))
            }
        case .inventoryItem(let itemID):
            InventoryItemProfileView(itemID: itemID)
        case .economy:
            MobileEconomyOverviewView()
        case .pots:
            PotListView { potID in
                path.wrappedValue.append(.pot(potID))
            }
        case .pot(let potID):
            PotProfileView(potID: potID)
        case .gardens:
            GardenListView { gardenID in
                path.wrappedValue.append(.garden(gardenID))
            }
        case .garden(let gardenID):
            GardenProfileView(gardenID: gardenID)
        case .editGarden(let gardenID):
            EditGardenView(gardenID: gardenID)
        case .locations:
            LocationListView { locationID in
                path.wrappedValue.append(.location(locationID))
            }
        case .location(let locationID):
            LocationProfileView(locationID: locationID)
        case .editLocation(let locationID):
            EditLocationView(locationID: locationID)
        case .greenhouses:
            GreenhouseListView { greenhouseID in
                path.wrappedValue.append(.greenhouse(greenhouseID))
            }
        case .greenhouse(let greenhouseID):
            GreenhouseProfileView(greenhouseID: greenhouseID)
        case .collections:
            CollectionListView { collectionID in
                path.wrappedValue.append(.collection(collectionID))
            }
        case .collection(let collectionID):
            CollectionProfileView(collectionID: collectionID)
        case .tree(let treeID):
            if library.tree(id: treeID) != nil {
                TreeProfileView(treeID: treeID)
            } else {
                ContentUnavailableView("Tree not found", systemImage: "leaf")
            }
        case .treeShaping(let treeID):
            TreeShapingView(treeID: treeID)
        case .editTree(let treeID):
            EditTreeView(treeID: treeID)
        case .handbook:
            MobileHandbookChapterListView()
        case .handbookChapter(let chapter):
            MobileHandbookLessonListView(chapter: chapter)
        case .handbookLesson(let chapter, let lessonID):
            MobileHandbookLessonView(chapter: chapter, lessonID: lessonID)
        case .speciesLibrary:
            MobileSpeciesLibraryView()
        case .speciesProfile(let profileID):
            MobileSpeciesProfileView(profileID: profileID)
        case .fertilizerGuides:
            MobileFertilizerGuidesView()
        case .seedStratification:
            MobileSeedStratificationView()
        case .care:
            MobileCareFrontView()
        case .alerts:
            MobileAlertsListView()
        case .seasonalAlert(let alertID):
            MobileSeasonalAlertDetailLoader(alertID: alertID)
        case .seasonalAlertsSettings:
            MobileSeasonalAlertsSettingsView()
        case .carePage(let page):
            MobileCareWorkspaceView(initialPage: page)
        case .careCalendar:
            MobileCareCalendarListView()
        case .careCalendarEntry(let entryID):
            MobileCareCalendarEntryView(entryID: entryID)
        case .knowledgeShelf(let shelf):
            MobileKnowledgeShelfView(shelf: shelf)
        case .library:
            MobileLibraryView()
        case .images:
            MobileImagesBrowseView()
        case .imagesForTree(let treeID):
            MobileImagesBrowseView(focusedTreeID: treeID)
        case .work:
            MobileWorkBrowseView()
        case .bonsai(let treeID):
            BonsAIMobileHost(treeID: treeID)
        }
    }
}

#Preview {
    MobileRootView()
        .environment(DemoLibrary.preview)
}

/// System `TabView` does not report a second tap on the selected tab.
/// The gesture catches that tap and asks the root to clear the tab's path.
private struct MobileTabBarReselect: UIViewControllerRepresentable {
    var onReselect: (Int) -> Void

    func makeUIViewController(context: Context) -> Bridge {
        let bridge = Bridge()
        bridge.view.isUserInteractionEnabled = false
        bridge.view.backgroundColor = .clear
        return bridge
    }

    func updateUIViewController(_ bridge: Bridge, context: Context) {
        bridge.onReselect = onReselect
        DispatchQueue.main.async { [weak bridge] in
            bridge?.installIfNeeded()
        }
    }

    final class Bridge: UIViewController, UIGestureRecognizerDelegate {
        var onReselect: (Int) -> Void = { _ in }
        private weak var tabController: UITabBarController?
        private var tap: UITapGestureRecognizer?
        private var tappedIndex: Int?
        private var wasAlreadySelected = false

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            installIfNeeded()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            installIfNeeded()
        }

        func installIfNeeded() {
            guard let bar = resolvedTabController()?.tabBar else { return }
            if tap?.view === bar { return }
            if let tap {
                tap.view?.removeGestureRecognizer(tap)
            }
            let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
            tap.cancelsTouchesInView = false
            tap.delaysTouchesBegan = false
            tap.delaysTouchesEnded = false
            tap.delegate = self
            bar.addGestureRecognizer(tap)
            self.tap = tap
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let controller = resolvedTabController() else { return false }
            let index = itemIndex(at: touch.location(in: controller.tabBar), in: controller.tabBar)
            tappedIndex = index
            wasAlreadySelected = index == controller.selectedIndex
            return index != nil
        }

        @objc private func tapped(_ gesture: UITapGestureRecognizer) {
            guard gesture.state == .ended, wasAlreadySelected, let tappedIndex else { return }
            onReselect(tappedIndex)
        }

        private func resolvedTabController() -> UITabBarController? {
            if let tabBarController { return tabBarController }
            if let tabController { return tabController }
            guard let root = view.window?.rootViewController else { return nil }
            let found = Self.findTabController(in: root)
            tabController = found
            return found
        }

        private static func findTabController(in controller: UIViewController) -> UITabBarController? {
            if let tab = controller as? UITabBarController { return tab }
            for child in controller.children {
                if let found = findTabController(in: child) { return found }
            }
            return nil
        }

        private func itemIndex(at point: CGPoint, in bar: UITabBar) -> Int? {
            guard let items = bar.items, !items.isEmpty else { return nil }
            let controls = bar.subviews
                .compactMap { $0 as? UIControl }
                .filter { $0.bounds.width > 1 && $0.bounds.height > 1 }
                .sorted { $0.frame.minX < $1.frame.minX }
            if controls.count == items.count,
               let match = controls.firstIndex(where: { $0.frame.contains(point) }) {
                return match
            }
            let width = bar.bounds.width / CGFloat(items.count)
            guard width > 0 else { return nil }
            let index = Int(point.x / width)
            return items.indices.contains(index) ? index : nil
        }
    }
}
