//
//  DemoLibrary+CareParity.swift
//  Bonsai World
//
//  Care page queries and mutations — Mac Care / TaskService / bags / checklists.
//

import Foundation

extension DemoLibrary {
    // MARK: - Horizons for Care pages

    /// Pending Tasks/Schedules for work types through this month (Mac fertilizing / watering Care).
    func careDueThisMonth(workTypeIDs: Set<UUID>) -> [MobileTaskItem] {
        let items = pendingTasks(due: .overdue)
            + pendingTasks(due: .today)
            + pendingTasks(due: .thisWeek)
            + pendingTasks(due: .thisMonth)
        return dedupeCareItems(items.filter { workTypeIDs.contains($0.workTypeID) })
    }

    /// Pending through this year (Mac Repotting Care).
    func careDueThisYear(workTypeIDs: Set<UUID>) -> [MobileTaskItem] {
        let items = careDueThisMonth(workTypeIDs: workTypeIDs) + pendingTasks(due: .thisYear)
            .filter { workTypeIDs.contains($0.workTypeID) }
        return dedupeCareItems(items)
    }

    func careDueThisMonth(systemKinds: Set<CareTaskSystemKind>) -> [MobileTaskItem] {
        let items = pendingTasks(due: .overdue)
            + pendingTasks(due: .today)
            + pendingTasks(due: .thisWeek)
            + pendingTasks(due: .thisMonth)
        return dedupeCareItems(items.filter { item in
            guard case .task(let id) = item.source,
                  let kind = task(id: id)?.systemKind
            else { return false }
            return systemKinds.contains(kind)
        })
    }

    /// Recent Work for a Work Type (Mac Care Recent cards).
    func recentCareWork(workTypeID: UUID, limit: Int = 8) -> [WorkRecord] {
        workRecords
            .filter { $0.workTypeID == workTypeID }
            .sorted { $0.performedAt > $1.performedAt }
            .prefix(limit)
            .map { $0 }
    }

    func recentCareWork(workTypeIDs: Set<UUID>, limit: Int = 8) -> [WorkRecord] {
        workRecords
            .filter { workTypeIDs.contains($0.workTypeID) }
            .sorted { $0.performedAt > $1.performedAt }
            .prefix(limit)
            .map { $0 }
    }

    /// Health-category-ish Work Types used on Mac Health Care (pest/disease/pruning/pinch).
    static let careHealthWorkTypeIDs: Set<UUID> = [
        CanonicalWorkTypeID.branchPruning,
        CanonicalWorkTypeID.pinching,
        CanonicalWorkTypeID.id(n: 18),
        CanonicalWorkTypeID.id(n: 19),
        CanonicalWorkTypeID.id(n: 20),
        CanonicalWorkTypeID.id(n: 21)
    ]

    static let careSeasonalWorkTypeIDs: Set<UUID> = [
        CanonicalWorkTypeID.candleCutting,
        CanonicalWorkTypeID.pinching,
        CanonicalWorkTypeID.id(n: 25),
        CanonicalWorkTypeID.id(n: 26),
        CanonicalWorkTypeID.id(n: 27),
        CanonicalWorkTypeID.id(n: 28),
        CanonicalWorkTypeID.id(n: 29),
        CanonicalWorkTypeID.id(n: 30),
        CanonicalWorkTypeID.id(n: 31)
    ]

    static let careSeasonalSystemKinds: Set<CareTaskSystemKind> = [
        .pineCandlePinch, .mapleShootPinch, .juniperRunnerCut, .pineDecandle
    ]

    private func dedupeCareItems(_ items: [MobileTaskItem]) -> [MobileTaskItem] {
        var seen = Set<String>()
        return items.filter { item in
            let key = "\(item.treeID.uuidString)-\(item.workTypeID.uuidString)-\(item.source)"
            return seen.insert(key).inserted
        }
        .sorted {
            if $0.dueDate != $1.dueDate { return $0.dueDate < $1.dueDate }
            let left = tree(id: $0.treeID).map(MobileTreePresentation.title(for:)) ?? $0.title
            let right = tree(id: $1.treeID).map(MobileTreePresentation.title(for:)) ?? $1.title
            return left.localizedStandardCompare(right) == .orderedAscending
        }
    }

    // MARK: - Fertilizer bags (Mac FertilizerBagsService)

    /// Same UserDefaults key as Mac / MobileRegionalPreferences (avoid MainActor hop).
    private var fertilizerBagsIntervalWeeksValue: Int {
        let key = "falo.appSettings.fertilizerBagsIntervalWeeks"
        let stored = UserDefaults.standard.object(forKey: key) as? Int
        return min(26, max(1, stored ?? 6))
    }

    func treesOnFertilizerBags() -> [Tree] {
        myTrees
            .filter { $0.lastFertilizerBagReplacedAt != nil }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    func treesDueForFertilizerBags(now: Date = .now, calendar: Calendar = .current) -> [Tree] {
        treesOnFertilizerBags().filter { isFertilizerBagDue($0, now: now, calendar: calendar) }
    }

    func treesNotOnFertilizerBags() -> [Tree] {
        myTrees
            .filter { $0.lastFertilizerBagReplacedAt == nil }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    func isFertilizerBagDue(_ tree: Tree, now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard let last = tree.lastFertilizerBagReplacedAt else { return false }
        guard let next = calendar.date(
            byAdding: .weekOfYear,
            value: fertilizerBagsIntervalWeeksValue,
            to: calendar.startOfDay(for: last)
        ) else { return false }
        return calendar.startOfDay(for: now) >= next
    }

    func nextFertilizerBagReplaceDate(for tree: Tree, calendar: Calendar = .current) -> Date? {
        guard let last = tree.lastFertilizerBagReplacedAt else { return nil }
        return calendar.date(
            byAdding: .weekOfYear,
            value: fertilizerBagsIntervalWeeksValue,
            to: calendar.startOfDay(for: last)
        )
    }

    func startFertilizerBags(on treeIDs: [UUID], at date: Date = .now) {
        let day = Calendar.current.startOfDay(for: date)
        for id in treeIDs {
            guard var tree = tree(id: id), tree.isInCare else { continue }
            tree.lastFertilizerBagReplacedAt = day
            tree.modifiedDate = .now
            replaceTree(tree)
        }
        syncFertilizerBagsTask()
    }

    func markFertilizerBagsReplaced(for treeIDs: [UUID], at date: Date = .now) {
        let day = Calendar.current.startOfDay(for: date)
        for id in treeIDs {
            guard var tree = tree(id: id) else { continue }
            guard tree.lastFertilizerBagReplacedAt != nil else { continue }
            tree.lastFertilizerBagReplacedAt = day
            tree.modifiedDate = .now
            replaceTree(tree)
        }
        syncFertilizerBagsTask()
    }

    func stopFertilizerBags(on treeIDs: [UUID]) {
        for id in treeIDs {
            guard var tree = tree(id: id) else { continue }
            tree.lastFertilizerBagReplacedAt = nil
            tree.modifiedDate = .now
            replaceTree(tree)
        }
        syncFertilizerBagsTask()
    }

    /// Ensures one pending system CareTask when any enrolled tree is due (Mac sync).
    func syncFertilizerBagsTask() {
        guard CareAutomationStore.isOn(CareTaskSystemKind.fertilizerBags.rawValue) else {
            mutateCareTasks { tasks in
                tasks.removeAll { $0.systemKind == .fertilizerBags && $0.status == .pending }
            }
            return
        }
        let title = "Replace fertilizer bags"
        let dueIDs = treesDueForFertilizerBags().map(\.id)
        let weeks = fertilizerBagsIntervalWeeksValue
        mutateCareTasks { tasks in
            tasks.removeAll { $0.systemKind == .fertilizerBags && $0.status == .pending }
            guard !dueIDs.isEmpty else { return }
            tasks.append(
                CareTask(
                    title: title,
                    workTypeID: CanonicalWorkTypeID.fertilizing,
                    treeIDs: dueIDs,
                    systemKind: .fertilizerBags,
                    dueDate: Calendar.current.startOfDay(for: .now),
                    notes: "Bags due for replace (interval \(weeks) weeks)."
                )
            )
        }
    }

    // MARK: - Winter / Spring checklists

    private var winterReminderMonth: Int {
        let stored = UserDefaults.standard.object(forKey: "falo.appSettings.winterCareReminderMonth") as? Int
        return min(12, max(1, stored ?? 10))
    }

    private var winterReminderDay: Int {
        let stored = UserDefaults.standard.object(forKey: "falo.appSettings.winterCareReminderDay") as? Int
        return min(28, max(1, stored ?? 15))
    }

    private var springReminderMonth: Int {
        let stored = UserDefaults.standard.object(forKey: "falo.appSettings.springCareReminderMonth") as? Int
        return min(12, max(1, stored ?? 4))
    }

    private var springReminderDay: Int {
        let stored = UserDefaults.standard.object(forKey: "falo.appSettings.springCareReminderDay") as? Int
        return min(28, max(1, stored ?? 15))
    }

    /// Mac WinterCareService.isWinterCareActive — reminder window **or** forecast frost.
    func isWinterCareSeasonActive(
        snapshot: WeatherSnapshot? = nil,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        if hasReachedWinterReminderDate(now: now, calendar: calendar) { return true }
        return isWinterFrostRisk(snapshot: snapshot)
    }

    func hasReachedWinterReminderDate(now: Date = .now, calendar: Calendar = .current) -> Bool {
        let month = winterReminderMonth
        let day = winterReminderDay
        let year = calendar.component(.year, from: now)
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
            return false
        }
        let endYear = month >= 7 ? year + 1 : year
        guard let end = calendar.date(from: DateComponents(year: endYear, month: 3, day: 31)) else {
            return now >= start
        }
        return now >= start && now <= end
    }

    /// Settings frost threshold (Mac AppSettings.winterCareFrostCelsius).
    func isWinterFrostRisk(snapshot: WeatherSnapshot?) -> Bool {
        guard let snapshot, let today = snapshot.today else { return false }
        let threshold: Double
        if UserDefaults.standard.object(forKey: "falo.appSettings.winterCareFrostCelsius") != nil {
            threshold = UserDefaults.standard.double(forKey: "falo.appSettings.winterCareFrostCelsius")
        } else {
            threshold = 2
        }
        if today.minTemperatureCelsius <= threshold { return true }
        if let tomorrow = snapshot.tomorrow, tomorrow.minTemperatureCelsius <= threshold {
            return true
        }
        return false
    }

    func treesNeedingWinterCareChecklist(snapshot: WeatherSnapshot? = nil) -> [Tree] {
        LibraryWinterCareCatalog.treesNeedingChecklist(
            from: trees,
            winterCareActive: isWinterCareSeasonActive(snapshot: snapshot)
        )
        .sorted {
            MobileTreePresentation.title(for: $0)
                .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
        }
    }

    func treesPendingWinterStep(_ step: WinterCareStep, snapshot: WeatherSnapshot? = nil) -> [Tree] {
        treesNeedingWinterCareChecklist(snapshot: snapshot)
            .filter { !Set($0.winterCareCompletedSteps).contains(step) }
    }

    func completeWinterCareStep(_ step: WinterCareStep, for treeIDs: [UUID]) {
        for id in treeIDs {
            guard var tree = tree(id: id) else { continue }
            var steps = Set(tree.winterCareCompletedSteps)
            steps.insert(step)
            tree.winterCareCompletedSteps = WinterCareStep.allCases.filter { steps.contains($0) }
            tree.modifiedDate = .now
            replaceTree(tree)
        }
    }

    func isSpringCareSeasonActive(now: Date = .now, calendar: Calendar = .current) -> Bool {
        let month = springReminderMonth
        let day = springReminderDay
        let year = calendar.component(.year, from: now)
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
            return false
        }
        guard let end = calendar.date(from: DateComponents(year: year, month: 6, day: 30)) else {
            return now >= start
        }
        return now >= start && now <= end
    }

    func treesNeedingSpringCareChecklist() -> [Tree] {
        guard isSpringCareSeasonActive() else { return [] }
        return myTrees
            .filter {
                $0.placementStrategy == .seasonal
                    && $0.seasonPlacement == .winter
                    && !Set($0.springCareCompletedSteps).isSuperset(of: Set(SpringCareStep.allCases))
            }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    func completeSpringCareStep(_ step: SpringCareStep, for treeIDs: [UUID]) {
        for id in treeIDs {
            guard var tree = tree(id: id) else { continue }
            var steps = Set(tree.springCareCompletedSteps)
            steps.insert(step)
            tree.springCareCompletedSteps = SpringCareStep.allCases.filter { steps.contains($0) }
            if step == .moveToSummerPlacement {
                tree.seasonPlacement = .summer
            }
            tree.modifiedDate = .now
            replaceTree(tree)
        }
    }

    // MARK: - Greenhouse spring check (Mac GreenhouseCareService)

    static let greenhouseSpringCheckTaskTitle = "Check greenhouse heat / unlock vents"

    func isGreenhouseSpringCheckActive(now: Date = .now, calendar: Calendar = .current) -> Bool {
        hasReachedGreenhouseSpringReminderDate(now: now, calendar: calendar)
    }

    func hasReachedGreenhouseSpringReminderDate(now: Date = .now, calendar: Calendar = .current) -> Bool {
        let month = greenhouseReminderMonth
        let day = greenhouseReminderDay
        let year = calendar.component(.year, from: now)
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: day)),
              let end = calendar.date(from: DateComponents(year: year, month: 6, day: 30))
        else { return false }
        return now >= start && now <= end
    }

    private var greenhouseReminderMonth: Int {
        let stored = UserDefaults.standard.object(forKey: "falo.appSettings.greenhouseSpringReminderMonth") as? Int
        return min(12, max(1, stored ?? 4))
    }

    private var greenhouseReminderDay: Int {
        let stored = UserDefaults.standard.object(forKey: "falo.appSettings.greenhouseSpringReminderDay") as? Int
        return min(28, max(1, stored ?? 1))
    }

    /// Greenhouse / Cold Greenhouse / Polytunnel Locations not yet checked this calendar year.
    func locationsNeedingGreenhouseSpringCheck(
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [Location] {
        guard isGreenhouseSpringCheckActive(now: now, calendar: calendar) else { return [] }
        let year = calendar.component(.year, from: now)
        return orderedLocations
            .filter { location in
                guard location.environment.setting?.needsGreenhouseSpringCheck == true else { return false }
                return location.greenhouseSpringCheckYear != year
            }
    }

    func completeGreenhouseSpringCheck(
        for locationIDs: [UUID],
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        guard !locationIDs.isEmpty else { return }
        let year = calendar.component(.year, from: now)
        for id in locationIDs {
            guard let location = location(id: id),
                  location.environment.setting?.needsGreenhouseSpringCheck == true
            else { continue }
            setGreenhouseSpringCheckYear(id: id, year: year)
        }
        syncGreenhouseSpringCheckTask(now: now, calendar: calendar)
    }

    /// Keep the system Task in step with pending greenhouse Locations (Mac sync).
    func syncGreenhouseSpringCheckTask(now: Date = .now, calendar: Calendar = .current) {
        guard CareAutomationStore.isOn(CareTaskSystemKind.greenhouseSpringCheck.rawValue) else {
            mutateCareTasks { tasks in
                tasks.removeAll { $0.systemKind == .greenhouseSpringCheck && $0.status == .pending }
            }
            return
        }
        let needing = locationsNeedingGreenhouseSpringCheck(now: now, calendar: calendar)
        let needingIDs = needing.map(\.id)
        let notes = "Open Care → Spring Care for \(needingIDs.count) greenhouse location\(needingIDs.count == 1 ? "" : "s"). Check heat and unlock vents."
        let dueDate: Date = {
            let month = greenhouseReminderMonth
            let day = greenhouseReminderDay
            let year = calendar.component(.year, from: now)
            if let date = calendar.date(from: DateComponents(year: year, month: month, day: day)),
               date >= calendar.startOfDay(for: now) {
                return date
            }
            return calendar.startOfDay(for: now)
        }()

        mutateCareTasks { tasks in
            if let index = tasks.firstIndex(where: {
                $0.status == .pending && $0.systemKind == .greenhouseSpringCheck
            }) {
                if needingIDs.isEmpty {
                    tasks[index].status = .completed
                    tasks[index].completedAt = .now
                    tasks[index].modifiedDate = .now
                    return
                }
                tasks[index].locationIDs = needingIDs
                tasks[index].treeIDs = []
                tasks[index].title = Self.greenhouseSpringCheckTaskTitle
                tasks[index].notes = notes
                tasks[index].dueDate = dueDate
                tasks[index].modifiedDate = .now
                return
            }

            guard !needingIDs.isEmpty else { return }
            let workTypeID = CanonicalWorkTypeID.id(n: 27) // placement-ish fallback like Mac
            tasks.append(
                CareTask(
                    title: Self.greenhouseSpringCheckTaskTitle,
                    workTypeID: workTypeID,
                    locationIDs: needingIDs,
                    systemKind: .greenhouseSpringCheck,
                    dueDate: dueDate,
                    notes: notes
                )
            )
        }
    }

    /// Seasonal trees needing placement attention when Winter/Spring Care is active.
    func placementGapTrees() -> [Tree] {
        var result: [Tree] = []
        if isSpringCareSeasonActive() {
            result += myTrees.filter {
                $0.placementStrategy == .seasonal && $0.seasonPlacement == .winter
            }
        }
        if isWinterCareSeasonActive() {
            result += myTrees.filter {
                $0.placementStrategy == .seasonal && $0.seasonPlacement == .summer
            }
        }
        var seen = Set<UUID>()
        return result.filter { seen.insert($0.id).inserted }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    /// Mac Care → Placement bulk Season (same as ``WinterCareService/setSeasonPlacement``).
    func setSeasonPlacement(_ season: TreeSeasonPlacement, for treeIDs: [UUID]) {
        guard !treeIDs.isEmpty else { return }
        for treeID in treeIDs {
            guard var tree = tree(id: treeID), tree.isInCare else { continue }
            tree.seasonPlacement = season
            if season == .summer {
                tree.winterCareCompletedSteps = []
            } else {
                tree.winterCareCompletedSteps = WinterCareStep.allCases
                tree.springCareCompletedSteps = []
            }
            tree.syncStandingLocationFromPlacement()
            tree.modifiedDate = .now
            replaceTree(tree)
        }
    }

    func setTreeHealthStatus(_ status: TreeHealthStatus, for treeID: UUID) {
        guard var tree = tree(id: treeID) else { return }
        tree.healthStatus = status
        tree.modifiedDate = .now
        replaceTree(tree)
    }

    /// Completes every due watering occurrence instantly (Mac Water All Due).
    func waterAllDue() -> Int {
        let items = careDueThisMonth(workTypeIDs: [CanonicalWorkTypeID.watering])
            .filter {
                let day = Calendar.current.startOfDay(for: $0.dueDate)
                let today = Calendar.current.startOfDay(for: .now)
                return day <= today
            }
        var count = 0
        for item in items where item.isInstant {
            if completeOccurrenceInstantly(item) != nil {
                count += 1
            }
        }
        return count
    }
}
