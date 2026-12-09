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
    case collections
    case collection(UUID)
    case tree(UUID)
    case editTree(UUID)
    case handbook
    case handbookChapter(BonsaiHandbookChapter)
    case handbookLesson(BonsaiHandbookChapter, String)
    case speciesLibrary
    case speciesProfile(UUID)
    case fertilizerGuides
    case seedStratification
    case alerts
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
    case trees
    case tasks
    case care
    case more

    /// Matches the `TabView` child order in `MobileRootView`.
    init?(tabBarIndex: Int) {
        switch tabBarIndex {
        case 0: self = .home
        case 1: self = .trees
        case 2: self = .tasks
        case 3: self = .care
        case 4: self = .more
        default: return nil
        }
    }
}

struct MobileRootView: View {
    @Environment(DemoLibrary.self) private var library
    @Bindable private var preferences = MobileRegionalPreferences.shared
    @State private var selectedTab: MobileRootTab = .home
    @State private var homePath: [MobileRoute] = []
    @State private var treesPath: [MobileRoute] = []
    @State private var tasksPath: [MobileRoute] = []
    @State private var carePath: [MobileRoute] = []
    @State private var morePath: [MobileRoute] = []
    @State private var isShowingSettings = false

    var body: some View {
        TabView(selection: $selectedTab) {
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

            NavigationStack(path: $treesPath) {
                TreeListView()
                    .font(FaloTypography.caption)
                    .navigationDestination(for: MobileRoute.self) { route in
                        mobileDestination(route, path: $treesPath)
                            .font(FaloTypography.caption)
                    }
            }
            .tabItem { Label("Trees", systemImage: "leaf.fill") }
            .tag(MobileRootTab.trees)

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

            NavigationStack(path: $carePath) {
                MobileCareFrontView()
                    .font(FaloTypography.caption)
                    .navigationDestination(for: MobileRoute.self) { route in
                        mobileDestination(route, path: $carePath)
                            .font(FaloTypography.caption)
                    }
            }
            .tabItem { Label("Care", systemImage: "drop") }
            .tag(MobileRootTab.care)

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
        .toolbar(preferences.theme == .dark ? .hidden : .visible, for: .tabBar)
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
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if preferences.theme == .dark {
                darkMenu
            }
        }
        .environment(\.appendMobileRoute, appendRoute)
        .environment(\.openMobileTree, openTree)
        .sheet(isPresented: $isShowingSettings) {
            MobileSettingsView()
                .font(FaloTypography.caption)
                .environment(library)
        }
    }

    private var tasksBadgeCount: Int {
        library.pendingTasks(due: .overdue).count
    }

    /// Same destinations as the system menu. Forest green, matching the Mac sidebar in Dark.
    private var darkMenu: some View {
        HStack(spacing: 0) {
            darkMenuButton("Home", systemImage: "house.fill", tab: .home)
            darkMenuButton("Trees", systemImage: "leaf.fill", tab: .trees)
            darkMenuButton("Tasks", systemImage: "checklist", tab: .tasks, badge: tasksBadgeCount)
            darkMenuButton("Care", systemImage: "drop", tab: .care)
            darkMenuButton("More", systemImage: "ellipsis.circle", tab: .more)
        }
        .padding(.top, FaloSpacing.small)
        .padding(.bottom, FaloSpacing.xSmall)
        .background(BonsaiWorldColors.sidebar)
    }

    private func darkMenuButton(
        _ title: String,
        systemImage: String,
        tab: MobileRootTab,
        badge: Int = 0
    ) -> some View {
        let selected = selectedTab == tab
        return Button {
            selectTab(tab)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .regular))
                    .overlay(alignment: .topTrailing) {
                        if badge > 0 {
                            Text(badge > 99 ? "99+" : "\(badge)")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(BonsaiWorldColors.sidebar)
                                .padding(.horizontal, 4)
                                .background(BonsaiWorldColors.sidebarTextPrimary, in: Capsule())
                                .offset(x: 10, y: -6)
                        }
                    }
                Text(title)
                    .font(.system(size: 10, weight: selected ? .semibold : .regular))
            }
            .foregroundStyle(selected ? BonsaiWorldColors.sidebarAccent : BonsaiWorldColors.sidebarTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, FaloSpacing.xSmall)
            .background(selected ? BonsaiWorldColors.sidebarSelection : Color.clear, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    /// A second tap on the current tab leaves Handbook, a lesson, or any other pushed screen.
    private func selectTab(_ tab: MobileRootTab) {
        if selectedTab == tab {
            popToRoot(tab)
        } else {
            selectedTab = tab
        }
    }

    private func popToRoot(_ tab: MobileRootTab) {
        withAnimation {
            switch tab {
            case .home: homePath = []
            case .trees: treesPath = []
            case .tasks: tasksPath = []
            case .care: carePath = []
            case .more: morePath = []
            }
        }
    }

    private func openTree(_ treeID: UUID) {
        selectedTab = .trees
        treesPath = [.tree(treeID)]
    }

    private func appendRoute(_ route: MobileRoute) {
        switch route {
        case .tree(let id):
            openTree(id)
        case .myTrees:
            selectedTab = .trees
            treesPath = []
        case .tasks:
            selectedTab = .tasks
            tasksPath = []
        case .care:
            selectedTab = .care
            carePath = []
        case .carePage:
            selectedTab = .care
            carePath = [route]
        case .editTree(let id):
            selectedTab = .trees
            if treesPath.contains(.tree(id)) {
                treesPath.append(.editTree(id))
            } else {
                treesPath = [.tree(id), .editTree(id)]
            }
        default:
            switch selectedTab {
            case .home:
                homePath.append(route)
            case .trees:
                treesPath.append(route)
            case .tasks:
                tasksPath.append(route)
            case .care:
                carePath.append(route)
            case .more:
                morePath.append(route)
            }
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
            SoilMixListView { mixID in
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
