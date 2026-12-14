//
//  DemoLibrary.swift
//  Bonsai World
//
//  Mobile facade over the canonical Tree / WorkRecord / ImageAsset models.
//  Persists through MobileLibraryStore (iOS Application Support). Session-only
//  when constructed with `preview` for SwiftUI canvases.
//

import Darwin
import Foundation
import Observation
import UIKit

enum TreeProjectMoveError: Error, LocalizedError, Sendable {
    case notFound
    case notActive
    case noLinkedTrees
    case speciesRequired
    case mergeMethodMissing
    case locationRequired
    case createFailed

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Project not found."
        case .notActive:
            return "Only Active projects can be finished."
        case .noLinkedTrees:
            return "Link at least one tree before Move to Tree."
        case .speciesRequired:
            return "Set genus and species on the project (or linked trees) for a PRJ code."
        case .mergeMethodMissing:
            return "Disposal method “Merged to new tree” is missing from Reference Data."
        case .locationRequired:
            return "Linked trees need a location before merge."
        case .createFailed:
            return "Could not create the merged tree."
        }
    }
}

@Observable
final class DemoLibrary: @unchecked Sendable {
    private let store: MobileLibraryStore?

    private(set) var trees: [Tree]
    private(set) var workRecords: [WorkRecord]
    private(set) var collections: [Collection]
    private(set) var locations: [Location]
    /// Greenhouses / cold frames / tunnels — 1:1 with a Location (`Database/Greenhouses.json`).
    private(set) var greenhouses: [Greenhouse]
    private(set) var gardens: [Garden]
    private(set) var careTasks: [CareTask]
    private(set) var careSchedules: [CareSchedule]
    private(set) var yamadoriTrips: [Yamadori]
    private(set) var yamadoriFinds: [YamadoriFind]
    private(set) var seedBatches: [SeedBatch]
    private(set) var journalEntries: [JournalEntry]
    private(set) var soilStockItems: [SoilStockItem]
    @ObservationIgnored private var soilStockPreferences = SoilInventoryPreferences()
    private(set) var soilMixes: [SoilMix]
    /// Settings → Reference Data flat lists (standalone; seeded from PreviewData).
    private(set) var referenceCatalog: MobileReferenceCatalog
    private(set) var inventoryStock: [InventoryStockItem]
    /// Economy Other Assets / Education / Services (`Database/EconomyLedger.json`).
    private(set) var economyLedgerEntries: [EconomyLedgerEntry]
    private(set) var pots: [Pot]
    private(set) var displayTables: [DisplayTable]
    private(set) var nurseryPropagationProjects: [NurseryPropagationProject]
    /// Design / forest Projects (Mac `Database/Projects.json`).
    private(set) var treeProjects: [TreeProject]
    private(set) var potBrands: [PotBrand]
    private(set) var potMakers: [PotMaker]
    /// Seed version written with Pot Brands & Makers (Mac `LibraryPotBrandsFile`).
    @ObservationIgnored private var potBrandsSeedVersion: Int?
    /// Grower display name (Settings → User Profile). Same field as Mac User Profile.
    private(set) var growerName: String
    /// Optional email (Settings → User Profile). Stored in UserProfile.json with Mac.
    private(set) var growerEmail: String
    /// Canonical ImageAsset catalog.
    private(set) var imageAssets: [UUID: ImageAsset]
    /// Original JPEG bytes keyed by ImageAsset.id (memory cache of on-disk originals).
    private(set) var imageJPEGData: [UUID: Data]
    /// Non-destructive presentation recipes (`Images/Presentations.json`). Key = imageID + contextID.
    @ObservationIgnored private var presentationRecipes: [String: ImagePresentationMetadata] = [:]
    /// Bumps when a crop recipe is saved or reset so thumbs reload.
    private(set) var presentationRevision = 0
    @ObservationIgnored private var jpegOrder: [UUID] = []
    /// Must not be observed — mutating during image layout would re-enter SwiftUI forever.
    @ObservationIgnored private var pendingImagePaths: Set<String> = []
    private var waitingForICloudLibrary = false
    private let jpegCacheLimit = 4
    /// Set when load fails. Existing files are left untouched; demo is not reseeded.
    private(set) var lastLoadError: String?
    /// Set when a save fails. In-memory changes remain; files are not replaced with demo.
    private(set) var lastSaveError: String?
    /// Newest library-file modification seen at the last load. Used to pick up Mac saves.
    @ObservationIgnored private var loadedContentStamp: String?
    @ObservationIgnored private var refreshTimer: Timer?
    /// Failed photos try again on this signal. Successful photos ignore it.
    nonisolated static let missingImageRetry = Notification.Name("no.olafbarmen.BonsaiWorld.missingImageRetry")
    @ObservationIgnored private var missingImageRetryTimer: Timer?
    /// Ignores our own writes for a moment so a save does not reload the screen.
    @ObservationIgnored private var suppressRefreshUntil: Date?
    /// Open Field forms (Edit Collection, etc.) — pause disk/iCloud poll so SwiftUI sheets are not remounted mid-typing.
    @ObservationIgnored private var formEditingDepth = 0
    @ObservationIgnored private var derivativeBackfillTask: Task<Void, Never>?
    @ObservationIgnored private var isDerivativeBackfillRunning = false
    /// Last WriterLease.updatedAt successfully loaded (not merely requested).
    @ObservationIgnored private var lastAppliedWriterLeaseAt: Date? = DemoLibrary.storedLastAppliedWriterLeaseAt()
    private static let lastAppliedWriterLeaseKey = "bonsai.mobile.lastAppliedWriterLeaseAt"
    /// True only after a materialized iCloud Trees.json load that is not behind Mac stamp/lease.
    @ObservationIgnored private var iCloudCatalogReadyToWrite = false
    /// Next `persistAll` writes Trees.json without merge (Delete Tree must not resurrect).
    @ObservationIgnored private var nextTreesPersistReplacesCatalog = false
    @ObservationIgnored private var lastCatalogDownloadAttemptAt: Date?
    @ObservationIgnored private var lastCatalogZipHealAttemptAt: Date?
    /// Set when CatalogSyncStamp says Mac has more trees than this session.
    private(set) var catalogSyncBehindMessage: String?
    /// Incoming catalog that would wipe or shrink memory — grower must choose before adopt.
    private(set) var pendingCatalogAdoption: PendingCatalogAdoption?

    /// P1 CloudKit Tree sync (local working disk + record transport).
    @ObservationIgnored var cloudSyncApplier: MobileLibraryCloudSyncApplier?
    @ObservationIgnored private var cloudSyncEngine: LibraryCloudSyncEngine?
    @ObservationIgnored private var isApplyingCloudKit = false
    /// Tree IDs mutated since the last persist — enqueue only these (not the full catalog).
    @ObservationIgnored private var pendingCloudKitTreeIDs: Set<UUID> = []

    struct PendingCatalogAdoption: Equatable {
        var incomingTrees: [Tree]
        var reason: LibraryCatalogChoiceReason
    }

    /// Grower confirmed adopting the pending catalog (may be empty).
    func confirmPendingCatalogAdoption() {
        guard let pending = pendingCatalogAdoption else { return }
        trees = pending.incomingTrees
        pendingCatalogAdoption = nil
        waitingForICloudLibrary = false
        persistAll()
    }

    /// Grower declined — keep memory.
    func declinePendingCatalogAdoption() {
        pendingCatalogAdoption = nil
    }

    /// True when the grower must choose before accepting a cloud catalog.
    var needsCatalogAdoptionChoice: Bool {
        pendingCatalogAdoption != nil
    }
    @ObservationIgnored private var treesCatalogLocator: ICloudTreesCatalogLocator?
    @ObservationIgnored private var mediaLocator: ICloudLibraryMediaLocator?

    /// App launch — load preferred package (local or iCloud). Missing local Trees.json starts empty.
    convenience init() {
        self.init(store: .resolvedPreferredWithoutLookup())
    }

    /// SwiftUI previews — sample data, no disk.
    static var preview: DemoLibrary {
        DemoLibrary(
            trees: DemoLibrary.sampleTrees,
            workRecords: [],
            imageAssets: [:],
            imageJPEGData: [:]
        )
    }

    init(store: MobileLibraryStore) {
        self.store = store
        self.trees = []
        self.workRecords = []
        self.collections = []
        self.locations = []
        self.greenhouses = []
        self.gardens = []
        self.careTasks = []
        self.careSchedules = []
        self.yamadoriTrips = []
        self.yamadoriFinds = []
        self.seedBatches = []
        self.journalEntries = []
        self.soilStockItems = []
        self.soilStockPreferences = SoilInventoryPreferences()
        self.soilMixes = []
        self.referenceCatalog = .seededFromPreview()
        self.inventoryStock = []
        self.economyLedgerEntries = []
        self.pots = []
        self.displayTables = []
        self.nurseryPropagationProjects = []
        self.treeProjects = []
        self.potBrands = []
        self.potMakers = []
        self.potBrandsSeedVersion = nil
        self.growerName = ""
        self.growerEmail = ""
        self.imageAssets = [:]
        self.imageJPEGData = [:]
        attachSeasonalAlertsPackage(store)
        loadOrSeed()
        // scenePhase.onChange does not fire for the initial .active — request a Trees download on launch.
        if store.isICloudDrive {
            startTreesCatalogLocatorIfNeeded()
            startMediaLocatorIfNeeded()
            scheduleImmediateCloudCatalogPull()
        }
        startLibraryRefresh()
        startMissingImageRetries()
        startCloudSyncIfNeeded()
    }

    private func startCloudSyncIfNeeded() {
        guard store != nil, cloudSyncApplier == nil else { return }
        Task { @MainActor [weak self] in
            guard let self, self.cloudSyncApplier == nil else { return }
            let engine = LibraryCloudSyncEngine()
            let applier = MobileLibraryCloudSyncApplier(library: self, syncEngine: engine)
            self.cloudSyncEngine = engine
            self.cloudSyncApplier = applier
            applier.start()
            await self.refreshCloudSyncStatusCache()
        }
    }

    /// Cached for UI — engine is MainActor; DemoLibrary is not.
    @ObservationIgnored private var cachedCloudSyncStatusLine =
        LibraryCloudSyncEngine.isEnabled ? "CloudKit sync is starting…" : "CloudKit sync is off."
    @ObservationIgnored private var cachedCloudSyncLastError: String?

    var cloudSyncStatusSummaryLine: String { cachedCloudSyncStatusLine }

    var cloudSyncLastErrorDescription: String? { cachedCloudSyncLastError }

    func refreshCloudSyncStatusCache() async {
        let line: String
        let error: String?
        if let engine = cloudSyncEngine {
            line = await MainActor.run { engine.statusSummaryLine }
            error = await MainActor.run { engine.lastErrorDescription }
        } else {
            line = LibraryCloudSyncEngine.isEnabled
                ? "CloudKit sync is starting…"
                : "CloudKit sync is off."
            error = nil
        }
        cachedCloudSyncStatusLine = line
        cachedCloudSyncLastError = error
    }

    func fetchCloudSyncNow() async {
        if let engine = cloudSyncEngine {
            await engine.fetchNow()
        }
        await refreshCloudSyncStatusCache()
    }

    var keepFullOriginalsOnPhone: Bool {
        get { LibraryCloudSyncEngine.keepFullOriginalsOnPhone }
        set {
            LibraryCloudSyncEngine.keepFullOriginalsOnPhone = newValue
            if !newValue {
                purgeLocalOriginalsKeepingDerivatives()
            }
        }
    }

    /// Removes on-device Originals files; Thumbnails / Previews stay (P2 fewer Originals).
    func purgeLocalOriginalsKeepingDerivatives() {
        guard let store else { return }
        let originals = store.rootURL
            .appendingPathComponent(MobileLibraryPackageLayout.imagesOriginals, isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: originals,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else { return }
        for file in files {
            try? FileManager.default.removeItem(at: file)
        }
    }

    /// P1 — merge Tree records from CloudKit into the local catalog.
    func applyCloudKitTreePayloads(_ payloads: [LibraryCloudTreePayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = JSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = trees.firstIndex(where: { $0.id == payload.treeID }) {
                    trees.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Tree.self, from: data)
            else { continue }
            if let index = trees.firstIndex(where: { $0.id == remote.id }) {
                // Strict newer — equal stamps skip (no persist / echo storm).
                if remote.modifiedDate > trees[index].modifiedDate {
                    trees[index] = remote
                    changed = true
                }
            } else {
                trees.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        nextTreesPersistReplacesCatalog = true
        persistAll()
    }

    // MARK: - CloudKit Garden + Location sync

    func enqueueTreeCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            if deleted {
                self?.cloudSyncApplier?.noteLocalTreeDeleted(id: id)
            } else {
                self?.cloudSyncApplier?.noteLocalTreeSaved(id: id)
            }
        }
    }

    /// Marks a tree for a single-record CloudKit push on the next successful persist.
    private func markTreeDirtyForCloudKit(_ id: UUID) {
        guard !isApplyingCloudKit else { return }
        pendingCloudKitTreeIDs.insert(id)
    }

    func enqueueGardenCloudKitIfNeeded(id: UUID, deleted: Bool) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalGarden(id: id, deleted: deleted)
        }
    }

    func enqueueLocationCloudKitIfNeeded(id: UUID, deleted: Bool) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalLocation(id: id, deleted: deleted)
        }
    }

    func enqueueTreeProjectCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalTreeProject(id: id, deleted: deleted)
        }
    }

    func enqueueCareTaskCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalCareTask(id: id, deleted: deleted)
        }
    }

    func enqueueCareScheduleCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalCareSchedule(id: id, deleted: deleted)
        }
    }

    func enqueueWorkCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalWork(id: id, deleted: deleted)
        }
    }

    /// Manual Collections + Favorite Trees only — the engine drops other system IDs.
    func enqueueCollectionCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalCollection(id: id, deleted: deleted)
        }
    }

    func enqueuePotCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalPot(id: id, deleted: deleted)
        }
    }

    func enqueueYamadoriTripCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalYamadori(id: id, deleted: deleted)
        }
    }

    func enqueueYamadoriFindCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalYamadoriFind(id: id, deleted: deleted)
        }
    }

    func enqueueSeedBatchCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalSeedBatch(id: id, deleted: deleted)
        }
    }

    func enqueueNurseryProjectCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalNurseryProject(id: id, deleted: deleted)
        }
    }

    func enqueueJournalEntryCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalJournalEntry(id: id, deleted: deleted)
        }
    }

    /// Newest first — same order as Mac `JournalService.history(for:)`.
    func journalHistory(for treeID: UUID) -> [JournalEntry] {
        journalEntries
            .filter { $0.treeID == treeID }
            .sorted { $0.recordedAt > $1.recordedAt }
    }

    @discardableResult
    func addJournalEntry(
        treeID: UUID,
        recordedAt: Date = .now,
        text: String,
        isBeforeOwnership: Bool = false
    ) -> JournalEntry? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let entry = JournalEntry(
            treeID: treeID,
            recordedAt: recordedAt,
            text: trimmed,
            isBeforeOwnership: isBeforeOwnership
        )
        journalEntries.append(entry)
        persistAll()
        enqueueJournalEntryCloudKitIfNeeded(id: entry.id)
        return entry
    }

    @discardableResult
    func updateJournalEntry(_ entry: JournalEntry) -> JournalEntry? {
        let trimmed = entry.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let index = journalEntries.firstIndex(where: { $0.id == entry.id }) else { return nil }
        var updated = entry
        updated.text = trimmed
        updated.modifiedDate = .now
        journalEntries[index] = updated
        persistAll()
        enqueueJournalEntryCloudKitIfNeeded(id: updated.id)
        return updated
    }

    func deleteJournalEntry(id: UUID) {
        guard journalEntries.contains(where: { $0.id == id }) else { return }
        journalEntries.removeAll { $0.id == id }
        persistAll()
        enqueueJournalEntryCloudKitIfNeeded(id: id, deleted: true)
    }

    func enqueueSoilStockCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalSoilStock(id: id, deleted: deleted)
        }
    }

    func enqueueSoilMixCloudKitIfNeeded(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        Task { @MainActor [weak self] in
            self?.cloudSyncApplier?.noteLocalSoilMix(id: id, deleted: deleted)
        }
    }

    /// Enqueues every SeedBatch that was added, changed, or removed since `before`.
    func enqueueSeedBatchChangesCloudKitIfNeeded(since before: [SeedBatch]) {
        guard !isApplyingCloudKit else { return }
        let previous = Dictionary(before.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let currentIDs = Set(seedBatches.map(\.id))
        for batch in seedBatches where previous[batch.id] != batch {
            enqueueSeedBatchCloudKitIfNeeded(id: batch.id)
        }
        for id in previous.keys where !currentIDs.contains(id) {
            enqueueSeedBatchCloudKitIfNeeded(id: id, deleted: true)
        }
    }

    /// Enqueues every NurseryPropagationProject that was added, changed, or removed since `before`.
    func enqueueNurseryProjectChangesCloudKitIfNeeded(since before: [NurseryPropagationProject]) {
        guard !isApplyingCloudKit else { return }
        let previous = Dictionary(before.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let currentIDs = Set(nurseryPropagationProjects.map(\.id))
        for project in nurseryPropagationProjects where previous[project.id] != project {
            enqueueNurseryProjectCloudKitIfNeeded(id: project.id)
        }
        for id in previous.keys where !currentIDs.contains(id) {
            enqueueNurseryProjectCloudKitIfNeeded(id: id, deleted: true)
        }
    }

    /// Enqueues every Care Task that was added, changed, or removed since `before`.
    func enqueueCareTaskChangesCloudKitIfNeeded(since before: [CareTask]) {
        guard !isApplyingCloudKit else { return }
        let previous = Dictionary(before.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let currentIDs = Set(careTasks.map(\.id))
        for task in careTasks where previous[task.id] != task {
            enqueueCareTaskCloudKitIfNeeded(id: task.id)
        }
        for id in previous.keys where !currentIDs.contains(id) {
            enqueueCareTaskCloudKitIfNeeded(id: id, deleted: true)
        }
    }

    /// Enqueues every Care Schedule that was added, changed, or removed since `before`.
    func enqueueCareScheduleChangesCloudKitIfNeeded(since before: [CareSchedule]) {
        guard !isApplyingCloudKit else { return }
        let previous = Dictionary(before.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let currentIDs = Set(careSchedules.map(\.id))
        for schedule in careSchedules where previous[schedule.id] != schedule {
            enqueueCareScheduleCloudKitIfNeeded(id: schedule.id)
        }
        for id in previous.keys where !currentIDs.contains(id) {
            enqueueCareScheduleCloudKitIfNeeded(id: id, deleted: true)
        }
    }

    /// Enqueues every Work record that was added, changed, or removed since `before`.
    func enqueueWorkChangesCloudKitIfNeeded(since before: [WorkRecord]) {
        guard !isApplyingCloudKit else { return }
        let previous = Dictionary(before.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let currentIDs = Set(workRecords.map(\.id))
        for record in workRecords where previous[record.id] != record {
            enqueueWorkCloudKitIfNeeded(id: record.id)
        }
        for id in previous.keys where !currentIDs.contains(id) {
            enqueueWorkCloudKitIfNeeded(id: id, deleted: true)
        }
    }

    private static func cloudKitJSONEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func cloudKitJSONDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// Gardens as CloudKit payloads (ISO8601 JSON, same keys as `Gardens.json`).
    func cloudKitGardenPayloadsForUpload() -> [LibraryCloudGardenPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return gardens.compactMap { garden in
            guard let data = try? encoder.encode(garden) else { return nil }
            return LibraryCloudGardenPayload(
                gardenID: garden.id,
                modifiedAt: garden.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// Locations as CloudKit payloads (ISO8601 JSON, same keys as Mac `LocationReference`).
    func cloudKitLocationPayloadsForUpload() -> [LibraryCloudLocationPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return locations.compactMap { location in
            guard let data = try? encoder.encode(location) else { return nil }
            return LibraryCloudLocationPayload(
                locationID: location.id,
                modifiedAt: location.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// Tree Projects as CloudKit payloads (ISO8601 JSON, same keys as Mac `Projects.json`).
    func cloudKitTreeProjectPayloadsForUpload() -> [LibraryCloudTreeProjectPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return treeProjects.compactMap { project in
            guard let data = try? encoder.encode(project) else { return nil }
            return LibraryCloudTreeProjectPayload(
                projectID: project.id,
                modifiedAt: project.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Tree Project records from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitTreeProjectPayloads(_ payloads: [LibraryCloudTreeProjectPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = treeProjects.firstIndex(where: { $0.id == payload.projectID }) {
                    treeProjects.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(TreeProject.self, from: data)
            else { continue }
            if let index = treeProjects.firstIndex(where: { $0.id == remote.id }) {
                let local = treeProjects[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                treeProjects[index] = remote
                changed = true
            } else {
                treeProjects.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Care Tasks as CloudKit payloads (ISO8601 JSON, same keys as Mac `Tasks.json`).
    func cloudKitCareTaskPayloadsForUpload() -> [LibraryCloudCareTaskPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return careTasks.compactMap { task in
            guard let data = try? encoder.encode(task) else { return nil }
            return LibraryCloudCareTaskPayload(
                taskID: task.id,
                modifiedAt: task.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Care Task records from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitCareTaskPayloads(_ payloads: [LibraryCloudCareTaskPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = careTasks.firstIndex(where: { $0.id == payload.taskID }) {
                    careTasks.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(CareTask.self, from: data)
            else { continue }
            if let index = careTasks.firstIndex(where: { $0.id == remote.id }) {
                let local = careTasks[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                careTasks[index] = remote
                changed = true
            } else {
                careTasks.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
        refreshTodayTasksNotification()
    }

    /// Care Schedules as CloudKit payloads (ISO8601 JSON, same keys as Mac `Schedules.json`).
    func cloudKitCareSchedulePayloadsForUpload() -> [LibraryCloudCareSchedulePayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return careSchedules.compactMap { schedule in
            guard let data = try? encoder.encode(schedule) else { return nil }
            return LibraryCloudCareSchedulePayload(
                scheduleID: schedule.id,
                modifiedAt: schedule.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Care Schedule records from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitCareSchedulePayloads(_ payloads: [LibraryCloudCareSchedulePayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = careSchedules.firstIndex(where: { $0.id == payload.scheduleID }) {
                    careSchedules.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(CareSchedule.self, from: data)
            else { continue }
            if let index = careSchedules.firstIndex(where: { $0.id == remote.id }) {
                let local = careSchedules[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                careSchedules[index] = remote
                changed = true
            } else {
                careSchedules.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
        refreshTodayTasksNotification()
    }

    /// Manual Collections + Favorite Trees as CloudKit payloads (ISO8601 JSON, same keys as Mac `Collections.json`).
    func cloudKitCollectionPayloadsForUpload() -> [LibraryCloudCollectionPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return collections.filter(\.syncsViaCloudKit).compactMap { collection in
            guard let data = try? encoder.encode(collection) else { return nil }
            return LibraryCloudCollectionPayload(
                collectionID: collection.id,
                modifiedAt: collection.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Manual Collections + Favorite Trees from CloudKit (last write wins on `modifiedDate`).
    /// Other system Smart Collections are never touched, and system IDs are never deleted.
    func applyCloudKitCollectionPayloads(_ payloads: [LibraryCloudCollectionPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                guard !SystemSmartCollections.ids.contains(payload.collectionID),
                      let index = collections.firstIndex(where: { $0.id == payload.collectionID }),
                      collections[index].isManual
                else { continue }
                collections.remove(at: index)
                changed = true
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Collection.self, from: data),
                  remote.syncsViaCloudKit
            else { continue }
            if let index = collections.firstIndex(where: { $0.id == remote.id }) {
                guard let merged = Collection.cloudKitMerge(local: collections[index], remote: remote) else {
                    continue
                }
                collections[index] = merged
                changed = true
            } else {
                collections.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        ensureSystemSmartCollections()
        persistAll()
    }

    /// Yamadori trips as CloudKit payloads (ISO8601 JSON, same keys as Mac `Yamadori.json`).
    func cloudKitYamadoriPayloadsForUpload() -> [LibraryCloudYamadoriPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return yamadoriTrips.compactMap { trip in
            guard let data = try? encoder.encode(trip) else { return nil }
            return LibraryCloudYamadoriPayload(
                yamadoriID: trip.id,
                modifiedAt: trip.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Yamadori trips from CloudKit (last write wins on `modifiedDate`).
    /// A deleted trip drops its local Finds (same as Mac); the originating device sends those Find deletes too.
    func applyCloudKitYamadoriPayloads(_ payloads: [LibraryCloudYamadoriPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = yamadoriTrips.firstIndex(where: { $0.id == payload.yamadoriID }) {
                    yamadoriTrips.remove(at: index)
                    yamadoriFinds.removeAll { $0.yamadoriID == payload.yamadoriID }
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Yamadori.self, from: data)
            else { continue }
            if let index = yamadoriTrips.firstIndex(where: { $0.id == remote.id }) {
                let local = yamadoriTrips[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                yamadoriTrips[index] = remote
                changed = true
            } else {
                yamadoriTrips.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Yamadori Finds as CloudKit payloads (ISO8601 JSON, same keys as Mac `Yamadori.json`).
    func cloudKitYamadoriFindPayloadsForUpload() -> [LibraryCloudYamadoriFindPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return yamadoriFinds.compactMap { find in
            guard let data = try? encoder.encode(find) else { return nil }
            return LibraryCloudYamadoriFindPayload(
                findID: find.id,
                modifiedAt: find.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Yamadori Finds from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitYamadoriFindPayloads(_ payloads: [LibraryCloudYamadoriFindPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = yamadoriFinds.firstIndex(where: { $0.id == payload.findID }) {
                    yamadoriFinds.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(YamadoriFind.self, from: data)
            else { continue }
            if let index = yamadoriFinds.firstIndex(where: { $0.id == remote.id }) {
                let local = yamadoriFinds[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                yamadoriFinds[index] = remote
                changed = true
            } else {
                yamadoriFinds.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Seed batches as CloudKit payloads (ISO8601 JSON; LWW on `updatedAt`).
    func cloudKitSeedBatchPayloadsForUpload() -> [LibraryCloudSeedBatchPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return seedBatches.compactMap { batch in
            guard let data = try? encoder.encode(batch) else { return nil }
            return LibraryCloudSeedBatchPayload(
                seedBatchID: batch.id,
                modifiedAt: batch.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge SeedBatches from CloudKit (last write wins on `updatedAt`).
    func applyCloudKitSeedBatchPayloads(_ payloads: [LibraryCloudSeedBatchPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = seedBatches.firstIndex(where: { $0.id == payload.seedBatchID }) {
                    seedBatches.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(SeedBatch.self, from: data)
            else { continue }
            if let index = seedBatches.firstIndex(where: { $0.id == remote.id }) {
                let local = seedBatches[index]
                guard remote.updatedAt >= local.updatedAt else { continue }
                var comparable = remote
                comparable.updatedAt = local.updatedAt
                if comparable == local { continue }
                seedBatches[index] = remote
                changed = true
            } else {
                seedBatches.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Nursery projects as CloudKit payloads (ISO8601 JSON; LWW on `updatedAt`).
    func cloudKitNurseryProjectPayloadsForUpload() -> [LibraryCloudNurseryProjectPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return nurseryPropagationProjects.compactMap { project in
            guard let data = try? encoder.encode(project) else { return nil }
            return LibraryCloudNurseryProjectPayload(
                nurseryProjectID: project.id,
                modifiedAt: project.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge NurseryPropagationProjects from CloudKit (last write wins on `updatedAt`).
    func applyCloudKitNurseryProjectPayloads(_ payloads: [LibraryCloudNurseryProjectPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = nurseryPropagationProjects.firstIndex(where: { $0.id == payload.nurseryProjectID }) {
                    nurseryPropagationProjects.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(NurseryPropagationProject.self, from: data)
            else { continue }
            if let index = nurseryPropagationProjects.firstIndex(where: { $0.id == remote.id }) {
                let local = nurseryPropagationProjects[index]
                guard remote.updatedAt >= local.updatedAt else { continue }
                var comparable = remote
                comparable.updatedAt = local.updatedAt
                if comparable == local { continue }
                nurseryPropagationProjects[index] = remote
                changed = true
            } else {
                nurseryPropagationProjects.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Journal entries as CloudKit payloads (ISO8601 JSON; LWW on `modifiedDate`).
    func cloudKitJournalEntryPayloadsForUpload() -> [LibraryCloudJournalEntryPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return journalEntries.compactMap { entry in
            guard let data = try? encoder.encode(entry) else { return nil }
            return LibraryCloudJournalEntryPayload(
                journalEntryID: entry.id,
                modifiedAt: entry.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Journal entries from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitJournalEntryPayloads(_ payloads: [LibraryCloudJournalEntryPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = journalEntries.firstIndex(where: { $0.id == payload.journalEntryID }) {
                    journalEntries.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(JournalEntry.self, from: data)
            else { continue }
            if let index = journalEntries.firstIndex(where: { $0.id == remote.id }) {
                let local = journalEntries[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                journalEntries[index] = remote
                changed = true
            } else {
                journalEntries.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Soil stock as CloudKit payloads (ISO8601 JSON; LWW on `updatedAt`).
    func cloudKitSoilStockPayloadsForUpload() -> [LibraryCloudSoilStockPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return soilStockItems.compactMap { item in
            guard let data = try? encoder.encode(item) else { return nil }
            return LibraryCloudSoilStockPayload(
                soilStockID: item.id,
                modifiedAt: item.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge SoilStockItem from CloudKit (last write wins on `updatedAt`).
    func applyCloudKitSoilStockPayloads(_ payloads: [LibraryCloudSoilStockPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = soilStockItems.firstIndex(where: { $0.id == payload.soilStockID }) {
                    soilStockItems.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(SoilStockItem.self, from: data)
            else { continue }
            if let index = soilStockItems.firstIndex(where: { $0.id == remote.id }) {
                let local = soilStockItems[index]
                guard remote.updatedAt >= local.updatedAt else { continue }
                var comparable = remote
                comparable.updatedAt = local.updatedAt
                if comparable == local { continue }
                soilStockItems[index] = remote
                changed = true
            } else {
                soilStockItems.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Soil mixes as CloudKit payloads (ISO8601 JSON; LWW on `modifiedDate`).
    func cloudKitSoilMixPayloadsForUpload() -> [LibraryCloudSoilMixPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return soilMixes.compactMap { mix in
            guard let data = try? encoder.encode(mix) else { return nil }
            return LibraryCloudSoilMixPayload(
                soilMixID: mix.id,
                modifiedAt: mix.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge SoilMix from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitSoilMixPayloads(_ payloads: [LibraryCloudSoilMixPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = soilMixes.firstIndex(where: { $0.id == payload.soilMixID }) {
                    soilMixes.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(SoilMix.self, from: data)
            else { continue }
            if let index = soilMixes.firstIndex(where: { $0.id == remote.id }) {
                let local = soilMixes[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                soilMixes[index] = remote
                changed = true
            } else {
                soilMixes.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Pots as CloudKit payloads (ISO8601 JSON, same keys as Mac `Pots.json`).
    func cloudKitPotPayloadsForUpload() -> [LibraryCloudPotPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return pots.compactMap { pot in
            do {
                let data = try encoder.encode(pot)
                return LibraryCloudPotPayload(
                    potID: pot.id,
                    modifiedAt: pot.modifiedDate,
                    deleted: false,
                    jsonData: data
                )
            } catch {
                print("CloudKit pot encode failed id=\(pot.id) name=\(pot.name): \(error)")
                return nil
            }
        }
    }

    /// Bumps every pot `modifiedDate` before a one-shot CloudKit resync upload.
    func bumpAllPotModifiedDatesForCloudResync() {
        let now = Date.now
        guard !pots.isEmpty else { return }
        for index in pots.indices {
            pots[index].modifiedDate = now
        }
        persistAll()
    }

    /// P1 — merge Pots from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitPotPayloads(_ payloads: [LibraryCloudPotPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        let obsolete = LibraryCloudKitSchema.obsoletePotIDs
        var changed = false
        for payload in payloads {
            if payload.deleted || obsolete.contains(payload.potID) {
                if let index = pots.firstIndex(where: { $0.id == payload.potID }) {
                    pots.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Pot.self, from: data)
            else { continue }
            if obsolete.contains(remote.id) { continue }
            if let index = pots.firstIndex(where: { $0.id == remote.id }) {
                let local = pots[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                pots[index] = remote
                changed = true
            } else {
                pots.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// Work records as CloudKit payloads (ISO8601 JSON, same keys as Mac `Work.json`).
    func cloudKitWorkPayloadsForUpload() -> [LibraryCloudWorkPayload] {
        let encoder = Self.cloudKitJSONEncoder()
        return workRecords.compactMap { record in
            guard let data = try? encoder.encode(record) else { return nil }
            return LibraryCloudWorkPayload(
                workID: record.id,
                modifiedAt: record.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    /// P1 — merge Work records from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitWorkPayloads(_ payloads: [LibraryCloudWorkPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = workRecords.firstIndex(where: { $0.id == payload.workID }) {
                    workRecords.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(WorkRecord.self, from: data)
            else { continue }
            if let index = workRecords.firstIndex(where: { $0.id == remote.id }) {
                let local = workRecords[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                workRecords[index] = remote
                changed = true
            } else {
                workRecords.insert(remote, at: 0)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// P1 — merge Garden records from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitGardenPayloads(_ payloads: [LibraryCloudGardenPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                // Never remove the last Garden.
                if gardens.count > 1, let index = gardens.firstIndex(where: { $0.id == payload.gardenID }) {
                    gardens.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Garden.self, from: data)
            else { continue }
            if let index = gardens.firstIndex(where: { $0.id == remote.id }) {
                let local = gardens[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                gardens[index] = remote
                changed = true
            } else {
                gardens.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        resolveDefaultGardenAfterCloudKitMerge()
        ensureOneDefaultGarden()
        persistAll()
        syncSpeciesCare()
    }

    /// Two devices may each mark a different Garden default — keep the most recently edited one.
    private func resolveDefaultGardenAfterCloudKitMerge() {
        let defaults = gardens.filter(\.isDefault)
        guard defaults.count > 1 else { return }
        let winner = defaults.max { lhs, rhs in
            if lhs.modifiedDate != rhs.modifiedDate { return lhs.modifiedDate < rhs.modifiedDate }
            return lhs.id.uuidString > rhs.id.uuidString
        }
        guard let winner else { return }
        applyDefaultGarden(id: winner.id)
    }

    /// P1 — merge Location records from CloudKit (last write wins on `modifiedDate`).
    func applyCloudKitLocationPayloads(_ payloads: [LibraryCloudLocationPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = Self.cloudKitJSONDecoder()
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if let index = locations.firstIndex(where: { $0.id == payload.locationID }) {
                    locations.remove(at: index)
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Location.self, from: data)
            else { continue }
            if let index = locations.firstIndex(where: { $0.id == remote.id }) {
                let local = locations[index]
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                locations[index] = remote
                changed = true
            } else {
                locations.append(remote)
                changed = true
            }
        }
        guard changed else { return }
        persistAll()
    }

    /// P1 — merge Image catalog + Thumbnail bytes from CloudKit.
    func applyCloudKitImagePayloads(_ payloads: [LibraryCloudImagePayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var changed = false
        for payload in payloads {
            if payload.deleted {
                discardImageAsset(id: payload.imageID, enqueueCloudKit: false)
                changed = true
                continue
            }
            if let jpeg = payload.thumbnailJPEG, !jpeg.isEmpty {
                MobileLocalDerivativeStore.save(id: payload.imageID, kind: .thumbnail, data: jpeg)
                MobileImageThumbnail.seedCache(imageID: payload.imageID, data: jpeg)
                if let store, !store.isICloudDrive {
                    try? store.saveImageData(
                        jpeg,
                        relativePath: MobileImageDerivativeKind.thumbnail.relativePath(id: payload.imageID)
                    )
                }
                changed = true
            }
            guard let json = payload.jsonData,
                  let remote = try? decoder.decode(ImageAsset.self, from: json)
            else { continue }
            if let local = imageAssets[remote.id], remote.modifiedDate < local.modifiedDate {
                continue
            }
            imageAssets[remote.id] = remote
            changed = true
        }
        guard changed else { return }
        if let store {
            try? persistImageCatalogIfSafe(store)
        }
        imageRevision += 1
        NotificationCenter.default.post(name: Self.missingImageRetry, object: nil)
    }

    /// P1 — merge Preview JPEG bytes from CloudKit.
    func applyCloudKitPreviewPayloads(_ payloads: [LibraryCloudPreviewPayload]) {
        guard !payloads.isEmpty else { return }
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        var changed = false
        for payload in payloads {
            if payload.deleted {
                try? FileManager.default.removeItem(
                    at: MobileLocalDerivativeStore.fileURL(id: payload.imageID, kind: .preview)
                )
                if let store, !store.isICloudDrive {
                    try? store.deleteImageData(
                        relativePath: MobileImageDerivativeKind.preview.relativePath(id: payload.imageID)
                    )
                }
                changed = true
                continue
            }
            guard let jpeg = payload.previewJPEG, !jpeg.isEmpty else { continue }
            MobileLocalDerivativeStore.save(id: payload.imageID, kind: .preview, data: jpeg)
            MobileImageThumbnail.seedCache(imageID: payload.imageID, data: jpeg)
            // List prefers Thumbnail — build one when CloudKit only sent Preview.
            if !MobileLocalDerivativeStore.exists(id: payload.imageID, kind: .thumbnail),
               let thumb = MobileImageDerivativeEncoder.jpegData(from: jpeg, kind: .thumbnail) {
                MobileLocalDerivativeStore.save(id: payload.imageID, kind: .thumbnail, data: thumb)
                MobileImageThumbnail.seedCache(imageID: payload.imageID, data: thumb)
            }
            if let store, !store.isICloudDrive {
                try? store.saveImageData(
                    jpeg,
                    relativePath: MobileImageDerivativeKind.preview.relativePath(id: payload.imageID)
                )
            }
            changed = true
        }
        guard changed else { return }
        imageRevision += 1
        NotificationCenter.default.post(name: Self.missingImageRetry, object: nil)
    }

    func cloudKitImageIDsForUpload() -> [UUID] {
        let treePhotoIDs = Set(trees.flatMap(\.imageIDs))
        var ordered: [UUID] = []
        var seen = Set<UUID>()
        for tree in trees {
            if let primary = tree.primaryImageID, seen.insert(primary).inserted {
                ordered.append(primary)
            }
        }
        for id in treePhotoIDs where seen.insert(id).inserted {
            ordered.append(id)
        }
        for id in imageAssets.keys where seen.insert(id).inserted {
            ordered.append(id)
        }
        return ordered
    }

    func cloudKitImagePayload(for imageID: UUID) -> LibraryCloudImagePayload? {
        guard let asset = imageAssets[imageID] else { return nil }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let json = try? encoder.encode(asset)
        let thumb = MobileLocalDerivativeStore.load(id: imageID, kind: .thumbnail)
            ?? (store.flatMap { store in
                store.residentImageData(
                    relativePath: MobileImageDerivativeKind.thumbnail.relativePath(id: imageID)
                )
            })
        return LibraryCloudImagePayload(
            imageID: imageID,
            modifiedAt: asset.modifiedDate,
            deleted: false,
            jsonData: json,
            thumbnailJPEG: thumb
        )
    }

    func cloudKitPreviewJPEG(for imageID: UUID) -> Data? {
        if let data = MobileLocalDerivativeStore.load(id: imageID, kind: .preview), !data.isEmpty {
            return data
        }
        if let store,
           let data = store.residentImageData(
            relativePath: MobileImageDerivativeKind.preview.relativePath(id: imageID)
           ),
           !data.isEmpty {
            return data
        }
        return nil
    }

    func fetchCloudKitChangesNow() async {
        await cloudSyncEngine?.fetchNow()
    }

    private func scheduleImmediateCloudCatalogPull() {
        DispatchQueue.main.async { [weak self] in
            self?.pullSharedLibraryFromCloud(forceReload: true)
        }
    }

    deinit {
        refreshTimer?.invalidate()
        missingImageRetryTimer?.invalidate()
        treesCatalogLocator?.stop()
        mediaLocator?.stop()
    }

    /// Asks photos that failed to try again. Leaves photos that already show.
    func retryMissingImages() {
        promoteDownloadedImages()
        NotificationCenter.default.post(name: Self.missingImageRetry, object: nil)
    }

    private func startMissingImageRetries() {
        guard store != nil, missingImageRetryTimer == nil else { return }
        // CloudDocs often needs repeated nudges — 10 minutes left every list blank.
        let timer = Timer(timeInterval: 12, repeats: true) { [weak self] _ in
            guard let self else { return }
            if !self.pendingImagePaths.isEmpty || self.store?.isICloudDrive == true {
                self.retryMissingImages()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        missingImageRetryTimer = timer
    }

    /// After trees land: list Images folders and request every thumbnail/preview the list needs.
    /// Metadata query alone is too slow / incomplete on a cold iPhone.
    private func hydrateTreePhotosFromCloud() {
        guard let store, store.isICloudDrive else { return }
        var ids = Set<UUID>()
        for tree in trees {
            if let primary = tree.primaryImageID { ids.insert(primary) }
            ids.formUnion(tree.imageIDs)
        }
        for assetID in imageAssets.keys {
            ids.insert(assetID)
        }
        guard !ids.isEmpty else { return }

        let root = store.rootURL
        let idList = Array(ids)
        Task.detached(priority: .utility) { [weak self] in
            CloudDownload.requestLibraryMaterialize(
                libraryRoot: root,
                includeOriginals: LibraryCloudSyncEngine.keepFullOriginalsOnPhone
            )
            CloudDownload.requestFolders(
                under: root,
                relativeFolders: [
                    "Images",
                    MobileLibraryPackageLayout.imagesThumbnails,
                    MobileLibraryPackageLayout.imagesPreviews,
                    MobileLibraryPackageLayout.imagesOriginals
                ]
            )
            for folder in [
                MobileLibraryPackageLayout.imagesThumbnails,
                MobileLibraryPackageLayout.imagesPreviews,
                MobileLibraryPackageLayout.imagesOriginals
            ] {
                _ = try? FileManager.default.contentsOfDirectory(
                    atPath: root.appendingPathComponent(folder, isDirectory: true).path
                )
            }

            var paths: [String] = []
            paths.reserveCapacity(idList.count * 4)
            for id in idList {
                paths.append(MobileImageDerivativeKind.thumbnail.relativePath(id: id))
                paths.append(MobileImageDerivativeKind.preview.relativePath(id: id))
                paths.append(ImageAsset.originalsRelativePath(id: id, fileExtension: "jpeg"))
                paths.append(ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"))
            }
            for path in paths {
                CloudDownload.forceRequest(root.appendingPathComponent(path, isDirectory: false))
            }
            print("Bonsai World: hydrating \(idList.count) photos (\(paths.count) download requests)")
            await MainActor.run {
                guard let self else { return }
                self.pendingImagePaths.formUnion(paths)
                self.retryMissingImages()
            }
        }
    }

    /// In-memory only (previews / isolated fixtures). Does not touch disk.
    init(
        trees: [Tree] = DemoLibrary.sampleTrees,
        workRecords: [WorkRecord] = [],
        imageAssets: [UUID: ImageAsset] = [:],
        imageJPEGData: [UUID: Data] = [:]
    ) {
        self.store = nil
        self.trees = trees
        self.collections = []
        self.locations = CanonicalLocationID.seedLocations
        self.greenhouses = []
        self.gardens = Garden.seedCatalog
        self.careTasks = DemoLibrary.sampleTasks(for: trees)
        self.careSchedules = []
        self.yamadoriTrips = []
        self.yamadoriFinds = []
        self.seedBatches = []
        self.journalEntries = []
        self.soilStockItems = []
        self.soilStockPreferences = SoilInventoryPreferences()
        self.soilMixes = []
        self.referenceCatalog = .seededFromPreview()
        self.inventoryStock = []
        self.economyLedgerEntries = []
        self.pots = []
        self.displayTables = []
        self.nurseryPropagationProjects = []
        self.treeProjects = []
        self.potBrands = PotBrandPreviewData.all
        self.potMakers = PotBrandPreviewData.makers
        self.potBrandsSeedVersion = PotBrandPreviewData.seedVersion
        self.growerName = "Olaf"
        self.growerEmail = ""
        self.imageAssets = imageAssets
        self.imageJPEGData = imageJPEGData
        if workRecords.isEmpty {
            self.workRecords = DemoLibrary.sampleWork(for: trees)
        } else {
            self.workRecords = workRecords
        }
    }

    /// Garden trees in care — Mac “My Trees”, not Yamadori nursery or former trees.
    var myTrees: [Tree] {
        trees.filter { $0.isInCare && !$0.yamadoriNursery }
    }

    /// Trees still in the Yamadori nursery (after Mark Collected, before Move to My Trees).
    var yamadoriNurseryTrees: [Tree] {
        trees
            .filter { $0.isInCare && $0.yamadoriNursery }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    /// Finds still in the field (Mac Uncollected Findings).
    var uncollectedYamadoriFindings: [YamadoriFind] {
        yamadoriFinds
            .filter(\.status.isUncollected)
            .sorted {
                $0.yamadoriCode.localizedStandardCompare($1.yamadoriCode) == .orderedAscending
            }
    }

    /// Abandoned or archived Finds (Former Findings — pre-collection exits).
    var formerYamadoriFindings: [YamadoriFind] {
        yamadoriFinds
            .filter { $0.status == .abandoned || $0.status == .archived }
            .sorted {
                if $0.modifiedDate != $1.modifiedDate { return $0.modifiedDate > $1.modifiedDate }
                return $0.yamadoriCode.localizedStandardCompare($1.yamadoriCode) == .orderedAscending
            }
    }

    /// Mac Transferred Trees: in care, source Yamadori, not nursery.
    /// The Tree record is enough — CloudKit does not sync the Find.
    var transferredYamadoriTrees: [Tree] {
        trees
            .filter { $0.isInCare && !$0.yamadoriNursery && $0.sourceYamadoriID != nil }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    func tree(id: UUID) -> Tree? {
        trees.first { $0.id == id }
    }

    func collection(id: UUID) -> Collection? {
        collections.first { $0.id == id }
    }

    func trees(in collection: Collection) -> [Tree] {
        collection.treeIDs.compactMap { tree(id: $0) }
    }

    /// Creates an empty Manual Collection. Membership starts empty.
    @discardableResult
    func addCollection(name: String, description: String = "") -> Collection? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }
        let collection = Collection(
            name: trimmedName,
            description: description.trimmingCharacters(in: .whitespacesAndNewlines),
            type: .manual,
            treeIDs: []
        )
        collections.append(collection)
        persistAll()
        enqueueCollectionCloudKitIfNeeded(id: collection.id)
        return collection
    }

    /// Updates Collection name and description. Preserves type, membership, appearance, and watering.
    func updateCollection(id: UUID, name: String, description: String) {
        guard let index = collections.firstIndex(where: { $0.id == id }) else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        collections[index].name = trimmedName
        collections[index].description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        collections[index].modifiedDate = .now
        persistAll()
        enqueueCollectionCloudKitIfNeeded(id: id)
    }

    /// Adds membership only — does not create or delete the Tree.
    func addTree(_ treeID: UUID, to collectionID: UUID) {
        guard let index = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        guard collections[index].isManual else { return }
        guard tree(id: treeID) != nil else { return }
        guard !collections[index].treeIDs.contains(treeID) else { return }
        collections[index].treeIDs.append(treeID)
        collections[index].modifiedDate = .now
        persistAll()
        enqueueCollectionCloudKitIfNeeded(id: collectionID)
    }

    /// Removes membership only — the Tree remains in the library.
    func removeTree(_ treeID: UUID, from collectionID: UUID) {
        guard let index = collections.firstIndex(where: { $0.id == collectionID }) else { return }
        guard collections[index].isManual else { return }
        guard collections[index].treeIDs.contains(treeID) else { return }
        collections[index].treeIDs.removeAll { $0 == treeID }
        collections[index].modifiedDate = .now
        persistAll()
        enqueueCollectionCloudKitIfNeeded(id: collectionID)
    }

    /// Deletes a Manual Collection. Trees stay in the library.
    func deleteCollection(id: UUID) {
        guard let index = collections.firstIndex(where: { $0.id == id }) else { return }
        guard collections[index].isManual else { return }
        collections.remove(at: index)
        persistAll()
        enqueueCollectionCloudKitIfNeeded(id: id, deleted: true)
    }

    /// Test helper — persist a Collection catalog change through the store.
    func replaceCollection(_ collection: Collection) {
        if let index = collections.firstIndex(where: { $0.id == collection.id }) {
            collections[index] = collection
        } else {
            collections.append(collection)
        }
        persistAll()
    }

    func location(id: UUID) -> Location? {
        locations.first { $0.id == id }
    }

    func locationName(for id: UUID) -> String? {
        location(id: id)?.name
    }

    var orderedLocations: [Location] {
        locations.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    func locations(inGarden gardenID: UUID) -> [Location] {
        orderedLocations.filter { $0.gardenID == gardenID }
    }

    func garden(id: UUID) -> Garden? {
        gardens.first { $0.id == id }
    }

    func gardenName(for id: UUID) -> String? {
        garden(id: id)?.name ?? CanonicalLocationID.gardenName(for: id)
    }

    var defaultGarden: Garden? {
        gardens.first(where: \.isDefault) ?? gardens.first
    }

    var orderedGardens: [Garden] {
        gardens.sorted {
            if $0.isDefault != $1.isDefault { return $0.isDefault && !$1.isDefault }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    /// Creates a Garden. Optional map pin is stored locally (iPhone-only works without sync).
    @discardableResult
    func addGarden(
        name: String,
        isDefault: Bool = false,
        address: String = "",
        postalCode: String = "",
        city: String = "",
        country: String = "",
        hemisphere: GardenHemisphere? = nil,
        season: GardenSeason? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) -> Garden? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }
        let garden = Garden(
            name: trimmedName,
            address: address.trimmingCharacters(in: .whitespacesAndNewlines),
            postalCode: postalCode.trimmingCharacters(in: .whitespacesAndNewlines),
            city: city.trimmingCharacters(in: .whitespacesAndNewlines),
            country: country.trimmingCharacters(in: .whitespacesAndNewlines),
            hemisphere: hemisphere,
            season: season,
            latitude: latitude,
            longitude: longitude,
            isDefault: isDefault || gardens.isEmpty,
            modifiedDate: .now
        )
        gardens.append(garden)
        if garden.isDefault {
            applyDefaultGarden(id: garden.id)
        } else {
            ensureOneDefaultGarden()
        }
        persistAll()
        enqueueGardenCloudKitIfNeeded(id: garden.id, deleted: false)
        return gardens.first { $0.id == garden.id }
    }

    /// Updates Garden Name, Default, and address fields. Preserves map coordinates unless `includePosition`.
    /// Climate is left unchanged unless `includeClimate` is true.
    func updateGarden(
        id: UUID,
        name: String,
        isDefault: Bool,
        address: String = "",
        postalCode: String = "",
        city: String = "",
        country: String = "",
        hemisphere: GardenHemisphere? = nil,
        season: GardenSeason? = nil,
        includeClimate: Bool = false,
        latitude: Double? = nil,
        longitude: Double? = nil,
        includePosition: Bool = false
    ) {
        guard let index = gardens.firstIndex(where: { $0.id == id }) else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        gardens[index].name = trimmedName
        gardens[index].address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        gardens[index].postalCode = postalCode.trimmingCharacters(in: .whitespacesAndNewlines)
        gardens[index].city = city.trimmingCharacters(in: .whitespacesAndNewlines)
        gardens[index].country = country.trimmingCharacters(in: .whitespacesAndNewlines)
        if includeClimate {
            gardens[index].hemisphere = hemisphere
            gardens[index].season = season
        }
        if includePosition {
            gardens[index].latitude = latitude
            gardens[index].longitude = longitude
        }
        gardens[index].modifiedDate = .now
        if isDefault {
            applyDefaultGarden(id: id)
        } else {
            gardens[index].isDefault = false
            ensureOneDefaultGarden()
        }
        persistAll()
        enqueueGardenCloudKitIfNeeded(id: id, deleted: false)
        if includeClimate {
            syncSpeciesCare()
        }
    }

    /// Deletes a Garden. Locations keep their gardenID. Cannot remove the last Garden.
    func deleteGarden(id: UUID) {
        guard gardens.count > 1 else { return }
        guard gardens.contains(where: { $0.id == id }) else { return }
        let wasDefault = gardens.first(where: { $0.id == id })?.isDefault == true
        gardens.removeAll { $0.id == id }
        if wasDefault, let first = gardens.first {
            applyDefaultGarden(id: first.id)
        } else {
            ensureOneDefaultGarden()
        }
        persistAll()
        enqueueGardenCloudKitIfNeeded(id: id, deleted: true)
    }

    private func applyDefaultGarden(id: UUID) {
        for index in gardens.indices {
            gardens[index].isDefault = gardens[index].id == id
        }
    }

    private func ensureOneDefaultGarden() {
        guard !gardens.contains(where: \.isDefault), let first = gardens.indices.first else { return }
        gardens[first].isDefault = true
    }

    /// Creates a Location. Garden and Location Type are stored on the record.
    @discardableResult
    func addLocation(
        name: String,
        description: String = "",
        notes: String = "",
        gardenID: UUID = CanonicalLocationID.defaultGardenID,
        locationTypeID: UUID = CanonicalLocationID.defaultLocationTypeID,
        geographicPosition: GeographicPosition? = nil
    ) -> Location? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return nil }
        let nextOrder = (locations.map(\.sortOrder).max() ?? 0) + 1
        let location = Location(
            name: trimmedName,
            gardenID: gardenID,
            locationTypeID: locationTypeID,
            locationDescription: description.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sortOrder: nextOrder,
            isSystemSeed: false,
            geographicPosition: geographicPosition
        )
        locations.append(location)
        persistAll()
        enqueueLocationCloudKitIfNeeded(id: location.id, deleted: false)
        return location
    }

    /// Updates Name, Description, Notes, Garden, Location Type, map pin, and Setting. Preserves sort and active.
    func updateLocation(
        id: UUID,
        name: String,
        description: String,
        notes: String,
        gardenID: UUID,
        locationTypeID: UUID,
        geographicPosition: GeographicPosition? = nil,
        environmentSetting: LocationEnvironmentSetting? = nil,
        environment: LocationEnvironmentProfile? = nil
    ) {
        guard let index = locations.firstIndex(where: { $0.id == id }) else { return }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        locations[index].name = trimmedName
        locations[index].locationDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        locations[index].notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        locations[index].gardenID = gardenID
        locations[index].locationTypeID = locationTypeID
        locations[index].geographicPosition = geographicPosition
        if let environment {
            locations[index].environment = environment
        } else {
            locations[index].environment.setting = environmentSetting
        }
        locations[index].modifiedDate = .now
        persistAll()
        enqueueLocationCloudKitIfNeeded(id: id, deleted: false)
    }

    /// Deletes a Location. Trees stay in the library; locationID is unchanged.
    func deleteLocation(id: UUID) {
        guard locations.contains(where: { $0.id == id }) else { return }
        locations.removeAll { $0.id == id }
        persistAll()
        enqueueLocationCloudKitIfNeeded(id: id, deleted: true)
    }

    /// Marks (or clears) greenhouse spring heat / vent check year on a Location.
    func setGreenhouseSpringCheckYear(id: UUID, year: Int?) {
        guard let index = locations.firstIndex(where: { $0.id == id }) else { return }
        locations[index].greenhouseSpringCheckYear = year
        locations[index].modifiedDate = .now
        persistAll()
        enqueueLocationCloudKitIfNeeded(id: id, deleted: false)
    }

    var orderedGreenhouses: [Greenhouse] {
        greenhouses
            .filter(\.isActive)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func greenhouse(id: UUID) -> Greenhouse? {
        greenhouses.first { $0.id == id }
    }

    func greenhouse(locationID: UUID) -> Greenhouse? {
        greenhouses.first { $0.locationID == locationID }
    }

    func greenhouses(inGarden gardenID: UUID) -> [Greenhouse] {
        orderedGreenhouses.filter { $0.gardenID == gardenID }
    }

    /// One-shot restore after the purge: Greenhouse rows from Locations again
    /// so the grower can delete manually. Does not run again.
    /// Ongoing rule: only Add Greenhouse adds to this list.
    @discardableResult
    func restoreGreenhousesFromLocationsForManualCleanupIfNeeded() -> Int {
        let key = "bw.greenhouses.restoredForManualCleanup.v1"
        guard !UserDefaults.standard.bool(forKey: key) else { return 0 }

        let linked = Set(greenhouses.map(\.locationID))
        let candidates = locations.filter { location in
            guard !linked.contains(location.id) else { return false }
            let typeName = CanonicalLocationID.locationTypeName(for: location.locationTypeID)
            return Self.isGreenhouseLocationCandidate(location, typeName: typeName)
        }

        var created = 0
        let now = Date.now
        for location in candidates {
            let typeName = CanonicalLocationID.locationTypeName(for: location.locationTypeID)
            let form = Self.inferredGreenhouseForm(for: location, typeName: typeName)
            let greenhouse = Greenhouse(
                locationID: location.id,
                gardenID: location.gardenID,
                name: location.name,
                form: form,
                hasHeating: form == .heatTent,
                needsSnowCheck: form == .freestanding || form == .wallMounted,
                needsWashAfterWinter: true,
                notes: location.notes,
                isActive: location.isActive,
                createdDate: now,
                modifiedDate: now
            )
            if greenhouses.contains(where: { $0.locationID == greenhouse.locationID }) {
                continue
            }
            greenhouses.append(greenhouse)
            created += 1
        }
        UserDefaults.standard.set(true, forKey: key)
        if created > 0 {
            persistAll()
        }
        return created
    }

    private static func isGreenhouseLocationCandidate(_ location: Location, typeName: String?) -> Bool {
        if let setting = location.environment.setting, setting.needsGreenhouseSpringCheck {
            return true
        }
        let type = (typeName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if type == "greenhouse" || type == "cold frame" || type == "polytunnel" {
            return true
        }
        let name = location.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let markers = ["drivhus", "kaldbenk", "polytunnel", "veksthus", "varmetelt", "tunnel"]
        return markers.contains { name.contains($0) }
    }

    private static func inferredGreenhouseForm(for location: Location, typeName: String?) -> GreenhouseForm {
        let name = location.name.lowercased()
        if name.contains("kaldbenk") || name.contains("cold frame") {
            return .coldFrame
        }
        if name.contains("varmetelt") || name.contains("heat tent") || name.contains("telt") {
            return .heatTent
        }
        if name.contains("vegg") || name.contains("wall") {
            return .wallMounted
        }
        if name.contains("polytunnel") {
            return .polytunnel
        }
        if name.contains("tunnel") {
            return .tunnel
        }
        switch location.environment.setting {
        case .coldGreenhouse: return .coldFrame
        case .polytunnel: return .polytunnel
        case .greenhouse, .indoor, .outdoor, .none: break
        }
        let type = (typeName ?? "").lowercased()
        if type == "cold frame" { return .coldFrame }
        if type == "polytunnel" { return .polytunnel }
        return .freestanding
    }

    @discardableResult
    func addGreenhouse(from draft: NewGreenhouseDraft) throws -> Greenhouse {
        let trimmed = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw MobileGreenhouseError.missingName }
        guard let gardenID = draft.gardenID else { throw MobileGreenhouseError.missingGarden }
        guard let locationTypeID = greenhouseLocationTypeID(named: draft.form.locationTypeName) else {
            throw MobileGreenhouseError.missingLocationType
        }

        let locationID: UUID
        if let existing = locations.first(where: {
            $0.gardenID == gardenID
                && $0.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame
        }) {
            if greenhouses.contains(where: { $0.locationID == existing.id }) {
                throw MobileGreenhouseError.duplicateLocation
            }
            if let index = locations.firstIndex(where: { $0.id == existing.id }) {
                locations[index].locationTypeID = locationTypeID
                locations[index].environment.setting = draft.form.environmentSetting
                locations[index].modifiedDate = .now
                enqueueLocationCloudKitIfNeeded(id: existing.id, deleted: false)
            }
            locationID = existing.id
        } else {
            var environment = LocationEnvironmentProfile.unset
            environment.setting = draft.form.environmentSetting
            let nextOrder = (locations.map(\.sortOrder).max() ?? 0) + 1
            let location = Location(
                name: trimmed,
                gardenID: gardenID,
                locationTypeID: locationTypeID,
                sortOrder: nextOrder,
                isSystemSeed: false,
                environment: environment
            )
            locations.append(location)
            enqueueLocationCloudKitIfNeeded(id: location.id, deleted: false)
            locationID = location.id
        }

        let now = Date.now
        let greenhouse = Greenhouse(
            locationID: locationID,
            gardenID: gardenID,
            name: trimmed,
            form: draft.form,
            frameMaterial: draft.frameMaterial,
            glazing: draft.glazing,
            glazingThicknessMillimetres: draft.glazingThicknessMillimetres,
            constructionNotes: draft.constructionNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            hasAutoWatering: draft.hasAutoWatering,
            autoWateringNotes: draft.autoWateringNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            hasPower: draft.hasPower,
            hasLighting: draft.hasLighting,
            hasHeating: draft.hasHeating || draft.form == .heatTent,
            needsSnowCheck: draft.needsSnowCheck,
            needsWashAfterWinter: draft.needsWashAfterWinter,
            temperatureCheckNotes: draft.temperatureCheckNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            origin: draft.origin,
            cost: draft.cost,
            brand: draft.brand.trimmingCharacters(in: .whitespacesAndNewlines),
            supplierName: draft.supplierName.trimmingCharacters(in: .whitespacesAndNewlines),
            supplierContact: draft.supplierContact.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdDate: now,
            modifiedDate: now
        )
        greenhouses.append(greenhouse)
        persistAll()
        return greenhouse
    }

    func updateGreenhouse(_ greenhouse: Greenhouse) throws {
        guard let index = greenhouses.firstIndex(where: { $0.id == greenhouse.id }) else {
            throw MobileGreenhouseError.notFound
        }
        var updated = greenhouse
        updated.name = greenhouse.name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.modifiedDate = .now
        guard !updated.name.isEmpty else { throw MobileGreenhouseError.missingName }

        syncGreenhouseLinkedLocation(from: updated)
        greenhouses[index] = updated
        persistAll()
    }

    func markGreenhouseSnowChecked(id: UUID, date: Date = .now) throws {
        guard var item = greenhouse(id: id) else { throw MobileGreenhouseError.notFound }
        item.lastSnowCheckDate = date
        item.modifiedDate = .now
        try updateGreenhouse(item)
    }

    func markGreenhouseWashed(id: UUID, year: Int = Calendar.current.component(.year, from: .now)) throws {
        guard var item = greenhouse(id: id) else { throw MobileGreenhouseError.notFound }
        item.lastWashYear = year
        item.modifiedDate = .now
        try updateGreenhouse(item)
    }

    func markGreenhouseSpringCheckDone(id: UUID, year: Int = Calendar.current.component(.year, from: .now)) throws {
        guard let item = greenhouse(id: id) else { throw MobileGreenhouseError.notFound }
        setGreenhouseSpringCheckYear(id: item.locationID, year: year)
    }

    func deleteGreenhouse(id: UUID, deleteLinkedLocation: Bool = true) throws {
        guard let item = greenhouse(id: id) else { throw MobileGreenhouseError.notFound }
        if !trees(at: item.locationID).isEmpty {
            throw MobileGreenhouseError.treesStillPresent
        }
        greenhouses.removeAll { $0.id == id }
        if deleteLinkedLocation {
            deleteLocation(id: item.locationID)
        } else {
            persistAll()
        }
    }

    private func syncGreenhouseLinkedLocation(from greenhouse: Greenhouse) {
        guard let index = locations.firstIndex(where: { $0.id == greenhouse.locationID }) else { return }
        locations[index].name = greenhouse.name
        locations[index].gardenID = greenhouse.gardenID
        locations[index].isActive = greenhouse.isActive
        locations[index].environment.setting = greenhouse.form.environmentSetting
        if let typeID = greenhouseLocationTypeID(named: greenhouse.form.locationTypeName) {
            locations[index].locationTypeID = typeID
        }
        locations[index].modifiedDate = .now
        enqueueLocationCloudKitIfNeeded(id: greenhouse.locationID, deleted: false)
    }

    private func greenhouseLocationTypeID(named name: String) -> UUID? {
        CanonicalLocationID.locationTypeCatalog
            .first { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }?
            .id
    }

    func trees(at locationID: UUID) -> [Tree] {
        trees
            .filter { $0.locationID == locationID }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    /// Bumps when a cloud photo finishes downloading, so lists can show it.
    private(set) var imageRevision = 0

    var isOpeningICloudLibrary: Bool {
        waitingForICloudLibrary && (trees.isEmpty || Self.isDemoSampleCatalog(trees))
    }

    /// Candidate relative paths for display, same order as Mac: preferred derivative →
    /// other derivative → Original. Works without a Catalog.json row. No disk I/O —
    /// safe on the main thread. Callers must resolve residency off the main actor.
    func imageDisplayCandidates(
        for imageID: UUID?,
        preferredMaxPixel: CGFloat = 512
    ) -> (root: URL, paths: [String])? {
        guard let imageID, let store else { return nil }
        let preferred = MobileImageDerivativeKind.preferred(forMaxPixel: preferredMaxPixel)
        let fallback: MobileImageDerivativeKind = preferred == .thumbnail ? .preview : .thumbnail
        return (
            store.rootURL,
            [preferred.relativePath(id: imageID), fallback.relativePath(id: imageID)]
                + originalCandidatePaths(for: imageID)
        )
    }

    /// Catalog path when known; otherwise the extensions Mac writes (mostly `.jpeg`).
    private func originalCandidatePaths(for imageID: UUID) -> [String] {
        if let path = imageAssets[imageID]?.relativePath {
            return [path]
        }
        return ["jpeg", "jpg", "png"].map {
            ImageAsset.originalsRelativePath(id: imageID, fileExtension: $0)
        }
    }

    /// Remember a path that failed to load so the refresh timer can promote it later.
    func notePendingImagePath(_ relativePath: String) {
        pendingImagePaths.insert(relativePath)
        guard let store else { return }
        CloudDownload.request(store.url(for: relativePath))
    }

    /// Local file for one photo. Prefers Thumbnail / Preview. Avoid calling from SwiftUI `body`
    /// on iCloud — use ``imageDisplayCandidates`` + background resolve instead.
    func residentImageURL(for imageID: UUID?, preferredMaxPixel: CGFloat = 512) -> URL? {
        guard let plan = imageDisplayCandidates(for: imageID, preferredMaxPixel: preferredMaxPixel),
              let store
        else { return nil }
        for relativePath in plan.paths {
            if store.isImageResident(relativePath: relativePath) {
                return store.url(for: relativePath)
            }
        }
        return nil
    }

    // MARK: - Presentation crop (Images/Presentations.json)

    private static func presentationKey(imageID: UUID, contextID: String?) -> String {
        "\(imageID.uuidString):\(contextID ?? "")"
    }

    func exactPresentationMetadata(
        for imageID: UUID,
        context: ImagePresentationContext?
    ) -> ImagePresentationMetadata? {
        presentationRecipes[Self.presentationKey(imageID: imageID, contextID: context?.rawValue)]
    }

    func legacyPresentationMetadata(for imageID: UUID) -> ImagePresentationMetadata? {
        presentationRecipes[Self.presentationKey(imageID: imageID, contextID: nil)]
    }

    /// Best recipe for list/hero display — tree thumbnail, then gallery, then legacy.
    func displayPresentationMetadata(for imageID: UUID) -> ImagePresentationMetadata? {
        exactPresentationMetadata(for: imageID, context: .treeThumbnail)
            ?? exactPresentationMetadata(for: imageID, context: .galleryCard)
            ?? legacyPresentationMetadata(for: imageID)
    }

    func savePresentationMetadata(_ items: [ImagePresentationMetadata]) {
        for item in items {
            let key = Self.presentationKey(imageID: item.sourceImageID, contextID: item.contextID)
            presentationRecipes[key] = item
        }
        persistPresentations()
        MobileImageThumbnail.clearCache(for: items.map(\.sourceImageID))
        presentationRevision += 1
        imageRevision += 1
    }

    func resetPresentationMetadata(for imageID: UUID) {
        presentationRecipes = presentationRecipes.filter { !$0.key.hasPrefix(imageID.uuidString) }
        persistPresentations()
        MobileImageThumbnail.clearCache(for: [imageID])
        presentationRevision += 1
        imageRevision += 1
    }

    /// Bytes for Crop Workspace — Original when available, else Preview / Thumbnail.
    func cropWorkspaceData(for imageID: UUID) -> Data? {
        jpegData(for: imageID)
    }

    private func persistPresentations() {
        guard let store else { return }
        do {
            try store.saveImagePresentations(Array(presentationRecipes.values))
            suppressRefreshUntil = Date().addingTimeInterval(2)
        } catch {
            lastSaveError = "Bonsai World could not save Presentations: \(error.localizedDescription)"
            print(lastSaveError ?? "")
        }
    }

    private func replacePresentationRecipes(_ items: [ImagePresentationMetadata]) {
        var next: [String: ImagePresentationMetadata] = [:]
        for recipe in items {
            next[Self.presentationKey(imageID: recipe.sourceImageID, contextID: recipe.contextID)] = recipe
        }
        presentationRecipes = next
        presentationRevision += 1
    }

    /// Original bytes when resident. Otherwise asks iCloud for the Original and returns the
    /// best resident Preview / Thumbnail (not cached, so the Original replaces it later).
    func jpegData(for imageID: UUID?) -> Data? {
        guard let imageID else { return nil }
        if let cached = imageJPEGData[imageID] { return cached }
        if let data = MobileLocalDerivativeStore.load(id: imageID, kind: .preview), !data.isEmpty {
            return data
        }
        if let data = MobileLocalDerivativeStore.load(id: imageID, kind: .thumbnail), !data.isEmpty {
            return data
        }
        guard let store else { return nil }
        let originals = originalCandidatePaths(for: imageID)
        for relativePath in originals {
            if let data = store.residentImageData(relativePath: relativePath), !data.isEmpty {
                rememberJPEG(imageID, data: data)
                return data
            }
        }
        pendingImagePaths.formUnion(originals)
        for kind in [MobileImageDerivativeKind.preview, .thumbnail] {
            let relativePath = kind.relativePath(id: imageID)
            if let data = store.residentImageData(relativePath: relativePath), !data.isEmpty {
                return data
            }
            pendingImagePaths.insert(relativePath)
        }
        return nil
    }

    func asset(id: UUID) -> ImageAsset? {
        imageAssets[id]
    }

    /// Library catalog newest-first (Mac Media → Images browse order).
    var orderedImageAssets: [ImageAsset] {
        imageAssets.values.sorted { lhs, rhs in
            if lhs.captureDate != rhs.captureDate {
                return lhs.captureDate > rhs.captureDate
            }
            return lhs.id.uuidString > rhs.id.uuidString
        }
    }

    /// Tree that references this catalog image, if any.
    func tree(forImageID imageID: UUID) -> Tree? {
        trees.first { $0.imageIDs.contains(imageID) }
    }

    /// Adds a JPEG original. New UUID. Becomes primary only when the tree has none.
    @discardableResult
    func addPhoto(
        to treeID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return nil }
        guard !jpegData.isEmpty else { return nil }

        let id = UUID()
        let now = Date.now
        let becomesPrimary = trees[index].primaryImageID == nil
        let asset = ImageAsset(
            id: id,
            fileName: fileName,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"),
            createdDate: now,
            modifiedDate: now,
            fileSize: Int64(jpegData.count),
            width: width,
            height: height,
            isPrimary: becomesPrimary,
            photoDate: now
        )
        imageAssets[id] = asset
        imageJPEGData[id] = jpegData
        if !trees[index].imageIDs.contains(id) {
            trees[index].imageIDs.append(id)
        }
        if becomesPrimary {
            trees[index].primaryImageID = id
        }
        trees[index].modifiedDate = now
        persistPhoto(asset, jpegData: jpegData)
        return asset
    }

    func setPrimaryImage(treeID: UUID, imageID: UUID) {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return }
        guard trees[index].imageIDs.contains(imageID) else { return }
        trees[index].primaryImageID = imageID
        trees[index].modifiedDate = .now
        for id in trees[index].imageIDs {
            guard var asset = imageAssets[id] else { continue }
            asset.isPrimary = (id == imageID)
            imageAssets[id] = asset
        }
        persistCatalogAndTrees()
    }

    func removePhoto(fromTree treeID: UUID, imageID: UUID) {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return }
        guard trees[index].imageIDs.contains(imageID) else { return }
        trees[index].imageIDs.removeAll { $0 == imageID }
        if trees[index].primaryImageID == imageID {
            trees[index].primaryImageID = trees[index].imageIDs.first
        }
        trees[index].modifiedDate = .now
        discardImageAsset(id: imageID)
        persistAll()
    }

    func work(for treeID: UUID) -> [WorkRecord] {
        workRecords
            .filter { $0.treeIDs.contains(treeID) }
            .sorted { $0.performedAt > $1.performedAt }
    }

    /// Most recent Repotting work date for a tree, if any.
    func lastRepotDate(for treeID: UUID) -> Date? {
        work(for: treeID)
            .first { $0.workTypeID == CanonicalWorkTypeID.repotting }?
            .performedAt
    }

    /// Trees that currently reference this Soil Mix.
    func trees(usingSoilMix mixID: UUID) -> [Tree] {
        myTrees
            .filter { $0.soilMixID == mixID }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    /// Same health rule as Mac Dashboard Attention (`needsAttention` or `recovering`).
    var treesNeedingAttention: [Tree] {
        myTrees
            .filter { $0.healthStatus == .needsAttention || $0.healthStatus == .recovering }
            .sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
    }

    /// Mac Dashboard “In Progress” — Shaping areas marked In Progress.
    struct ShapingInProgressItem: Identifiable, Hashable, Sendable {
        let treeID: UUID
        let treeTitle: String
        let area: ShapingAreaID
        let nextAction: String

        var id: String { "\(treeID.uuidString)|\(area.rawValue)" }
    }

    var shapingInProgressItems: [ShapingInProgressItem] {
        let areaOrder = Dictionary(
            uniqueKeysWithValues: ShapingAreaID.allCases.enumerated().map { ($1, $0) }
        )
        return myTrees.flatMap { tree -> [ShapingInProgressItem] in
            guard let areas = tree.shaping?.areas else { return [] }
            return areas.compactMap { key, record in
                guard record.status == .inProgress, let area = ShapingAreaID(rawValue: key) else { return nil }
                return ShapingInProgressItem(
                    treeID: tree.id,
                    treeTitle: MobileTreePresentation.title(for: tree),
                    area: area,
                    nextAction: record.nextAction.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        }
        .sorted { lhs, rhs in
            let byName = lhs.treeTitle.localizedStandardCompare(rhs.treeTitle)
            if byName != .orderedSame { return byName == .orderedAscending }
            return (areaOrder[lhs.area] ?? 0) < (areaOrder[rhs.area] ?? 0)
        }
    }

    func workPerformedToday() -> [WorkRecord] {
        workRecords
            .filter { Calendar.current.isDateInToday($0.performedAt) }
            .sorted { $0.performedAt > $1.performedAt }
    }

    func recentWork(limit: Int = 6) -> [WorkRecord] {
        Array(
            workRecords
                .sorted { $0.performedAt > $1.performedAt }
                .prefix(limit)
        )
    }

    func addWork(
        treeID: UUID,
        workTypeID: UUID,
        performedAt: Date = .now,
        notes: String = "",
        scheduleID: UUID? = nil,
        soilMixID: UUID? = nil,
        applySoilMix: Bool = false
    ) -> WorkRecord {
        let repotting = isRepottingWork(workTypeID)
        let recordSoilMixID = (repotting && applySoilMix) ? soilMixID : nil
        let record = WorkRecord(
            workTypeID: workTypeID,
            treeIDs: [treeID],
            performedAt: performedAt,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            soilMixID: recordSoilMixID,
            scheduleID: scheduleID
        )
        workRecords.insert(record, at: 0)
        if let index = trees.firstIndex(where: { $0.id == treeID }) {
            if repotting, applySoilMix {
                trees[index].soilMixID = soilMixID
            }
            if repotting {
                trees[index].lastRepottedDate = performedAt
            }
            trees[index].modifiedDate = .now
        }
        persistAll()
        enqueueWorkCloudKitIfNeeded(id: record.id)
        if repotting {
            syncAutoRepottingSchedule(for: treeID)
            persistAll()
        }
        return record
    }

    private func isRepottingWork(_ workTypeID: UUID) -> Bool {
        if workTypeID == CanonicalWorkTypeID.repotting { return true }
        return CanonicalWorkTypeID.name(for: workTypeID).localizedCaseInsensitiveContains("repot")
    }

    /// Field Tasks horizons — Mac Tasks segmented control.
    enum MobileTasksHorizon: String, CaseIterable, Identifiable, Hashable, Sendable {
        case overdue
        case today
        case thisWeek
        case thisMonth
        case thisYear
        case nextYear

        var id: Self { self }

        var title: String {
            switch self {
            case .overdue: "Overdue"
            case .today: "Today"
            case .thisWeek: "This Week"
            case .thisMonth: "This Month"
            case .thisYear: "This Year"
            case .nextYear: "Next Year"
            }
        }

        /// Same primary cases as the Mac Tasks segmented control.
        static let primaryPickerCases: [MobileTasksHorizon] = [.overdue, .today, .thisWeek, .thisMonth]

        var isPrimaryPickerCase: Bool { Self.primaryPickerCases.contains(self) }
    }

    /// One actionable row: a pending CareTask or a computed Schedule occurrence (Mac TaskOccurrence).
    struct MobileTaskItem: Identifiable, Hashable, Sendable {
        enum Source: Hashable, Sendable {
            case task(UUID)
            case schedule(UUID)
        }

        var id: String
        var source: Source
        var title: String
        var workTypeID: UUID
        var treeID: UUID
        var dueDate: Date
        var isInstant: Bool

        var careTaskID: UUID? {
            if case .task(let id) = source { return id }
            return nil
        }

        var scheduleID: UUID? {
            if case .schedule(let id) = source { return id }
            return nil
        }
    }

    func task(id: UUID) -> CareTask? {
        careTasks.first { $0.id == id }
    }

    /// Pending Repotting tasks for one tree, including dates that are not due yet.
    func pendingRepotTasks(forTree treeID: UUID) -> [CareTask] {
        careTasks
            .filter { task in
                guard task.status == .pending, task.treeIDs.contains(treeID) else { return false }
                if task.workTypeID == CanonicalWorkTypeID.repotting { return true }
                return CanonicalWorkTypeID.name(for: task.workTypeID).localizedCaseInsensitiveContains("repot")
            }
            .sorted { $0.dueDate < $1.dueDate }
    }

    func schedule(id: UUID) -> CareSchedule? {
        careSchedules.first { $0.id == id }
    }

    /// Creates a one-off CareTask for a single Tree. Title falls back to Work Type name.
    @discardableResult
    func addTask(
        title: String,
        workTypeID: UUID,
        treeID: UUID,
        dueDate: Date,
        notes: String = "",
        systemKind: CareTaskSystemKind? = nil
    ) -> CareTask? {
        guard tree(id: treeID) != nil else { return nil }
        guard CanonicalWorkTypeID.catalog.contains(where: { $0.id == workTypeID }) else { return nil }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = trimmedTitle.isEmpty
            ? CanonicalWorkTypeID.name(for: workTypeID)
            : trimmedTitle
        let task = CareTask(
            title: resolvedTitle,
            workTypeID: workTypeID,
            treeIDs: [treeID],
            systemKind: systemKind,
            dueDate: dueDate,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        careTasks.append(task)
        persistAll()
        enqueueCareTaskCloudKitIfNeeded(id: task.id)
        refreshTodayTasksNotification()
        return careTasks.first { $0.id == task.id }
    }

    /// Creates a CareSchedule for one Tree (Mac New Task → Repeats → Save Schedule).
    @discardableResult
    func addSchedule(
        title: String,
        workTypeID: UUID,
        treeID: UUID,
        recurrence: CareRecurrenceRule,
        seasonalWindow: CareScheduleSeasonalWindow? = nil,
        notes: String = ""
    ) -> CareSchedule? {
        guard tree(id: treeID) != nil else { return nil }
        guard CanonicalWorkTypeID.catalog.contains(where: { $0.id == workTypeID }) else { return nil }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = trimmedTitle.isEmpty
            ? CanonicalWorkTypeID.name(for: workTypeID)
            : trimmedTitle
        let schedule = CareSchedule(
            title: resolvedTitle,
            workTypeID: workTypeID,
            target: .trees(Set([treeID])),
            recurrence: recurrence,
            seasonalWindow: seasonalWindow,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        careSchedules.append(schedule)
        persistAll()
        enqueueCareScheduleCloudKitIfNeeded(id: schedule.id)
        refreshTodayTasksNotification()
        return schedule
    }

    /// Pending tree-scoped Tasks + due Schedule occurrences (Mac TaskService).
    func pendingTasks(due horizon: MobileTasksHorizon) -> [MobileTaskItem] {
        let now = Date.now
        let calendar = Calendar.current
        var items: [MobileTaskItem] = []

        for task in careTasks where task.status == .pending {
            let instant = Self.completesInstantly(workTypeID: task.workTypeID)
            let expires = Self.expiresIfMissed(workTypeID: task.workTypeID)
            if expires, Self.isOverdue(task.dueDate, now: now, calendar: calendar) {
                continue
            }
            for treeID in task.treeIDs {
                guard let tree = tree(id: treeID), tree.isInCare, !tree.yamadoriNursery else { continue }
                guard Self.belongs(dueDate: task.dueDate, expiresIfMissed: expires, to: horizon, now: now, calendar: calendar) else {
                    continue
                }
                items.append(
                    MobileTaskItem(
                        id: "\(task.id.uuidString)-\(treeID.uuidString)",
                        source: .task(task.id),
                        title: task.title,
                        workTypeID: task.workTypeID,
                        treeID: treeID,
                        dueDate: task.dueDate,
                        isInstant: instant
                    )
                )
            }
        }

        let currentMonth = calendar.component(.month, from: now)
        for schedule in careSchedules where schedule.isActive {
            if let window = schedule.seasonalWindow, !window.contains(month: currentMonth) {
                continue
            }
            // Day-part schedules stay Mac-only for now; interval cadences (incl. autoRepotting) expand here.
            guard schedule.recurrence.dayParts.isEmpty else { continue }
            let expires = Self.expiresIfMissed(workTypeID: schedule.workTypeID)
            for treeID in resolvedTreeIDs(for: schedule.target) {
                guard let tree = tree(id: treeID), tree.isInCare, !tree.yamadoriNursery else { continue }
                guard let rawDue = nextDueDate(for: schedule, treeID: treeID, calendar: calendar) else { continue }
                let dueDate: Date
                if expires, Self.isOverdue(rawDue, now: now, calendar: calendar) {
                    dueDate = calendar.startOfDay(for: now)
                } else {
                    dueDate = rawDue
                }
                guard Self.belongs(dueDate: dueDate, expiresIfMissed: expires, to: horizon, now: now, calendar: calendar) else {
                    continue
                }
                let title = schedule.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? CanonicalWorkTypeID.name(for: schedule.workTypeID)
                    : schedule.title
                items.append(
                    MobileTaskItem(
                        id: "schedule-\(schedule.id.uuidString)-\(treeID.uuidString)",
                        source: .schedule(schedule.id),
                        title: title,
                        workTypeID: schedule.workTypeID,
                        treeID: treeID,
                        dueDate: dueDate,
                        isInstant: true
                    )
                )
            }
        }

        // Prefer one row when Task and Schedule ask for the same work on the same tree.
        var seen = Set<String>()
        let deduped = items.filter { item in
            let key = "\(item.treeID.uuidString)-\(item.workTypeID.uuidString)"
            return seen.insert(key).inserted
        }

        return deduped.sorted {
            if $0.dueDate != $1.dueDate {
                return $0.dueDate < $1.dueDate
            }
            let left = taskSortTitle($0)
            let right = taskSortTitle($1)
            return left.localizedStandardCompare(right) == .orderedAscending
        }
    }

    /// Overdue then today tasks for one tree (field profile strip).
    func pendingTasks(forTree treeID: UUID) -> [MobileTaskItem] {
        pendingTasks(due: .overdue).filter { $0.treeID == treeID }
            + pendingTasks(due: .today).filter { $0.treeID == treeID }
    }

    /// Care Today — overdue + today (Mac Care → Today).
    func careTodayItems() -> [MobileTaskItem] {
        pendingTasks(due: .overdue) + pendingTasks(due: .today)
    }

    private func taskSortTitle(_ item: MobileTaskItem) -> String {
        let trimmed = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return CanonicalWorkTypeID.name(for: item.workTypeID)
    }

    private func resolvedTreeIDs(for target: CareScheduleTarget) -> [UUID] {
        switch target {
        case .trees(let ids):
            return Array(ids)
        case .location(let locationID):
            return trees.filter { $0.locationID == locationID && $0.isInCare }.map(\.id)
        case .genus(let genusID):
            return trees.filter { $0.genusID == genusID && $0.isInCare }.map(\.id)
        }
    }

    /// Next due for an interval schedule (Mac TaskService.nextDueDate).
    private func nextDueDate(for schedule: CareSchedule, treeID: UUID, calendar: Calendar) -> Date? {
        let lastPerformed = workRecords
            .filter { $0.treeIDs.contains(treeID) && $0.workTypeID == schedule.workTypeID }
            .map(\.performedAt)
            .max()

        if let postponed = schedule.postponedDueByTreeID[treeID] {
            let postponedDay = calendar.startOfDay(for: postponed)
            if lastPerformed == nil || lastPerformed! < postponedDay {
                return postponedDay
            }
        }

        let base = lastPerformed ?? schedule.createdDate
        guard let raw = calendar.date(
            byAdding: schedule.recurrence.unit.calendarComponent,
            value: schedule.recurrence.interval,
            to: base
        ) else { return nil }
        if schedule.systemKind == .autoRepotting {
            return Self.clampToRepottingSeason(raw, calendar: calendar)
        }
        return raw
    }

    /// March–May snap (Mac RepottingCareService.clampToRepottingSeason).
    static func clampToRepottingSeason(_ date: Date, calendar: Calendar = .current) -> Date {
        let month = calendar.component(.month, from: date)
        let year = calendar.component(.year, from: date)
        if (3...5).contains(month) {
            return calendar.startOfDay(for: date)
        }
        if month < 3 {
            return calendar.date(from: DateComponents(year: year, month: 3, day: 1))
                ?? calendar.startOfDay(for: date)
        }
        return calendar.date(from: DateComponents(year: year + 1, month: 3, day: 1))
            ?? calendar.startOfDay(for: date)
    }

    /// Completes a Task or Schedule occurrence (instant path).
    @discardableResult
    func completeOccurrenceInstantly(_ item: MobileTaskItem) -> WorkRecord? {
        switch item.source {
        case .task(let taskID):
            return completeTaskInstantly(id: taskID)
        case .schedule(let scheduleID):
            return completeScheduleOccurrence(scheduleID: scheduleID, treeID: item.treeID, workTypeID: item.workTypeID)
        }
    }

    /// Watering completes instantly (Blueprint §5.9). Writes Work + marks Task completed.
    @discardableResult
    func completeTaskInstantly(id: UUID) -> WorkRecord? {
        guard let index = careTasks.firstIndex(where: { $0.id == id }) else { return nil }
        let task = careTasks[index]
        guard task.status == .pending else { return nil }
        guard Self.completesInstantly(workTypeID: task.workTypeID) else { return nil }
        guard let treeID = task.treeIDs.first else { return nil }

        let record = WorkRecord(
            workTypeID: task.workTypeID,
            treeIDs: task.treeIDs,
            performedAt: .now,
            notes: "",
            scheduleID: task.id
        )
        workRecords.insert(record, at: 0)
        careTasks[index].status = .completed
        careTasks[index].completedAt = .now
        careTasks[index].resultingWorkRecordID = record.id
        careTasks[index].modifiedDate = .now
        if let treeIndex = trees.firstIndex(where: { $0.id == treeID }) {
            trees[treeIndex].modifiedDate = .now
        }
        persistAll()
        enqueueWorkCloudKitIfNeeded(id: record.id)
        enqueueCareTaskCloudKitIfNeeded(id: id)
        refreshTodayTasksNotification()
        return record
    }

    /// Logs Work for a Schedule occurrence — resets the cadence (Mac completeOccurrence).
    @discardableResult
    func completeScheduleOccurrence(
        scheduleID: UUID,
        treeID: UUID,
        workTypeID: UUID,
        performedAt: Date = .now,
        notes: String = "",
        soilMixID: UUID? = nil,
        applySoilMix: Bool = false
    ) -> WorkRecord? {
        guard schedule(id: scheduleID) != nil else { return nil }
        guard tree(id: treeID) != nil else { return nil }
        let record = addWork(
            treeID: treeID,
            workTypeID: workTypeID,
            performedAt: performedAt,
            notes: notes,
            scheduleID: scheduleID,
            soilMixID: soilMixID,
            applySoilMix: applySoilMix
        )
        if let plannedID = schedule(id: scheduleID)?.plannedPotByTreeID[treeID] {
            applyReservedPot(plannedID, toTreeID: treeID)
            if let index = careSchedules.firstIndex(where: { $0.id == scheduleID }) {
                careSchedules[index].plannedPotByTreeID.removeValue(forKey: treeID)
                careSchedules[index].modifiedDate = .now
                persistAll()
                enqueueCareScheduleCloudKitIfNeeded(id: scheduleID)
            }
        }
        clearSchedulePostpone(scheduleID: scheduleID, treeID: treeID)
        refreshTodayTasksNotification()
        return record
    }

    /// Marks Task completed after Add Work saved a WorkRecord.
    func completeTask(id: UUID, resultingWorkRecordID: UUID?) {
        guard let index = careTasks.firstIndex(where: { $0.id == id }) else { return }
        guard careTasks[index].status == .pending else { return }
        let treeID = careTasks[index].treeIDs.count == 1 ? careTasks[index].treeIDs.first : nil
        if let treeID {
            applyReservedPot(careTasks[index].plannedPotID, toTreeID: treeID)
        }
        careTasks[index].plannedPotID = nil
        careTasks[index].status = .completed
        careTasks[index].completedAt = .now
        careTasks[index].resultingWorkRecordID = resultingWorkRecordID
        careTasks[index].modifiedDate = .now
        persistAll()
        enqueueCareTaskCloudKitIfNeeded(id: id)
        refreshTodayTasksNotification()
    }

    /// Moves this CareTask due date only (Mac Postpone — this time only).
    func postponeTask(id: UUID, to date: Date) {
        guard let index = careTasks.firstIndex(where: { $0.id == id }) else { return }
        guard careTasks[index].status == .pending else { return }
        careTasks[index].dueDate = Calendar.current.startOfDay(for: date)
        careTasks[index].modifiedDate = .now
        persistAll()
        enqueueCareTaskCloudKitIfNeeded(id: id)
        refreshTodayTasksNotification()
    }

    /// Postpones one Task or Schedule occurrence (Mac postponeOccurrence).
    func postponeOccurrence(_ item: MobileTaskItem, to date: Date) {
        let due = Calendar.current.startOfDay(for: date)
        switch item.source {
        case .task(let taskID):
            postponeTask(id: taskID, to: due)
        case .schedule(let scheduleID):
            guard let index = careSchedules.firstIndex(where: { $0.id == scheduleID }) else { return }
            careSchedules[index].postponedDueByTreeID[item.treeID] = due
            careSchedules[index].modifiedDate = .now
            persistAll()
            enqueueCareScheduleCloudKitIfNeeded(id: scheduleID)
            refreshTodayTasksNotification()
        }
    }

    private func clearSchedulePostpone(scheduleID: UUID, treeID: UUID) {
        guard let index = careSchedules.firstIndex(where: { $0.id == scheduleID }) else { return }
        guard careSchedules[index].postponedDueByTreeID.removeValue(forKey: treeID) != nil else { return }
        careSchedules[index].modifiedDate = .now
        persistAll()
        enqueueCareScheduleCloudKitIfNeeded(id: scheduleID)
    }

    /// Mac SpeciesCareService.sync — pending pinch/cut jobs from garden climate.
    func syncSpeciesCare(now: Date = .now, calendar: Calendar = .current) {
        let hemisphere = defaultGarden?.hemisphere
        let season = defaultGarden?.season

        let tasksBefore = careTasks
        var changed = false
        for tree in trees where tree.isInCare {
            guard let job = SpeciesCareJob.job(
                speciesID: tree.speciesID,
                cultivarID: tree.cultivarID,
                botanicalName: tree.botanicalName
            ),
            CanonicalWorkTypeID.catalog.contains(where: { $0.id == job.workTypeID })
            else { continue }

            let key = job.systemKind.rawValue
            if !CareAutomationStore.isOn(key) {
                let before = careTasks.count
                careTasks.removeAll {
                    $0.status == .pending && $0.systemKind == job.systemKind && $0.treeIDs.contains(tree.id)
                }
                if careTasks.count != before { changed = true }
                continue
            }

            if let due = CareAutomationStore.manualDueDate(key: key, now: now, calendar: calendar) {
                changed = applyManualSpeciesDue(job: job, treeID: tree.id, due: due, calendar: calendar) || changed
                continue
            }

            guard let hemisphere, let season, season != .tropical,
                  let window = SpeciesCareCalendar.activeWindow(
                    job: job,
                    on: now,
                    hemisphere: hemisphere,
                    season: season,
                    calendar: calendar
                  )
            else { continue }

            let related = careTasks.filter {
                $0.systemKind == job.systemKind && $0.treeIDs.contains(tree.id)
            }
            let pending = related.first { $0.status == .pending }
            let covered = related.contains { window.covers($0.dueDate, calendar: calendar) }
            switch SpeciesCareCalendar.action(
                now: now,
                window: window,
                pendingDue: pending?.dueDate,
                covered: covered,
                calendar: calendar
            ) {
            case .none:
                break
            case .retire:
                guard let pending, let index = careTasks.firstIndex(where: { $0.id == pending.id }) else { break }
                careTasks[index].status = .cancelled
                careTasks[index].modifiedDate = .now
                changed = true
            case .create(let due):
                let task = CareTask(
                    title: job.title,
                    workTypeID: job.workTypeID,
                    treeIDs: [tree.id],
                    systemKind: job.systemKind,
                    dueDate: due,
                    notes: job.notes
                )
                careTasks.append(task)
                changed = true
            }
        }
        if changed {
            persistAll()
            enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
            refreshTodayTasksNotification()
        }
    }

    private func applyManualSpeciesDue(
        job: SpeciesCareJob,
        treeID: UUID,
        due: Date,
        calendar: Calendar
    ) -> Bool {
        let related = careTasks.filter {
            $0.systemKind == job.systemKind && $0.treeIDs.contains(treeID)
        }
        if let pending = related.first(where: { $0.status == .pending }),
           let index = careTasks.firstIndex(where: { $0.id == pending.id }) {
            guard !calendar.isDate(pending.dueDate, inSameDayAs: due) else { return false }
            careTasks[index].dueDate = due
            careTasks[index].modifiedDate = .now
            return true
        }
        guard !related.contains(where: { calendar.isDate($0.dueDate, inSameDayAs: due) }) else { return false }
        careTasks.append(
            CareTask(
                title: job.title,
                workTypeID: job.workTypeID,
                treeIDs: [treeID],
                systemKind: job.systemKind,
                dueDate: due,
                notes: job.notes
            )
        )
        return true
    }

    /// Settings → Care. Species, bags, greenhouse, and repotting sync here.
    /// Winter, Spring, and seasonal prep drop their pending task when turned off.
    func applyCareAutomationSettings() {
        if !CareAutomationStore.isOn(CareTaskSystemKind.winterCare.rawValue) {
            removePendingSystemTasks(.winterCare)
        }
        if !CareAutomationStore.isOn(CareTaskSystemKind.springCare.rawValue) {
            removePendingSystemTasks(.springCare)
        }
        for kind in CareTaskLibraryInventoryKind.seasonalPrepCases where !CareAutomationStore.isOn(kind.rawValue) {
            let tasksBefore = careTasks
            careTasks.removeAll { $0.status == .pending && $0.libraryInventoryKind == kind }
            if careTasks.count != tasksBefore.count {
                persistAll()
                enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
                refreshTodayTasksNotification()
            }
        }
        syncSpeciesCare()
        syncFertilizerBagsTask()
        syncGreenhouseSpringCheckTask()
        for tree in myTrees {
            syncAutoRepottingSchedule(for: tree.id)
        }
    }

    private func removePendingSystemTasks(_ kind: CareTaskSystemKind) {
        let tasksBefore = careTasks
        careTasks.removeAll { $0.status == .pending && $0.systemKind == kind }
        guard careTasks.count != tasksBefore.count else { return }
        persistAll()
        enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
        refreshTodayTasksNotification()
    }

    /// Active CareSchedules that cover this Tree.
    func activeSchedules(forTree treeID: UUID) -> [CareSchedule] {
        guard let tree = tree(id: treeID) else { return [] }
        return careSchedules
            .filter { schedule in
                guard schedule.isActive else { return false }
                switch schedule.target {
                case .trees(let ids):
                    return ids.contains(treeID)
                case .location(let locationID):
                    return tree.locationID == locationID
                case .genus(let genusID):
                    return tree.genusID == genusID
                }
            }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var orderedCareSchedules: [CareSchedule] {
        careSchedules.sorted {
            $0.title.localizedStandardCompare($1.title) == .orderedAscending
        }
    }

    func setCareScheduleActive(id: UUID, isActive: Bool) {
        guard let index = careSchedules.firstIndex(where: { $0.id == id }) else { return }
        careSchedules[index].isActive = isActive
        careSchedules[index].modifiedDate = .now
        persistAll()
        enqueueCareScheduleCloudKitIfNeeded(id: id)
    }

    func updateCareSchedule(
        id: UUID,
        title: String,
        notes: String,
        recurrence: CareRecurrenceRule,
        seasonalWindow: CareScheduleSeasonalWindow?
    ) {
        guard let index = careSchedules.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        careSchedules[index].title = trimmed.isEmpty
            ? CanonicalWorkTypeID.name(for: careSchedules[index].workTypeID)
            : trimmed
        careSchedules[index].notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        careSchedules[index].recurrence = recurrence
        careSchedules[index].seasonalWindow = seasonalWindow
        careSchedules[index].modifiedDate = .now
        persistAll()
        enqueueCareScheduleCloudKitIfNeeded(id: id)
    }

    func deleteCareSchedule(id: UUID) {
        if let schedule = careSchedules.first(where: { $0.id == id }) {
            for potID in schedule.plannedPotByTreeID.values {
                _ = releaseReservation(potID: potID)
            }
        }
        careSchedules.removeAll { $0.id == id }
        persistAll()
        enqueueCareScheduleCloudKitIfNeeded(id: id, deleted: true)
    }

    // MARK: - Yamadori

    var orderedYamadoriTrips: [Yamadori] {
        yamadoriTrips.sorted {
            let left = $0.tripDate ?? $0.createdDate
            let right = $1.tripDate ?? $1.createdDate
            if left != right { return left > right }
            return $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
        }
    }

    func yamadoriTrip(id: UUID) -> Yamadori? {
        yamadoriTrips.first { $0.id == id }
    }

    func yamadoriFind(id: UUID) -> YamadoriFind? {
        yamadoriFinds.first { $0.id == id }
    }

    func finds(forYamadoriID tripID: UUID) -> [YamadoriFind] {
        yamadoriFinds
            .filter { $0.yamadoriID == tripID }
            .sorted {
                if $0.createdDate != $1.createdDate { return $0.createdDate < $1.createdDate }
                return $0.yamadoriCode.localizedStandardCompare($1.yamadoriCode) == .orderedAscending
            }
    }

    /// Creates a Yamadori trip only (Mac New Yamadori). Finds via Add Find.
    @discardableResult
    func addYamadoriTrip(
        displayName: String,
        discoveryDate: Date? = .now,
        latitude: Double? = nil,
        longitude: Double? = nil,
        locationDescription: String = "",
        countryRegion: String = "",
        permissionNotes: String = "",
        notes: String = ""
    ) -> Yamadori? {
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        let now = Date.now
        let trip = Yamadori(
            displayName: name,
            tripDate: discoveryDate,
            createdDate: now,
            modifiedDate: now,
            latitude: latitude,
            longitude: longitude,
            locationDescription: locationDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            countryRegion: countryRegion.trimmingCharacters(in: .whitespacesAndNewlines),
            permissionNotes: permissionNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        yamadoriTrips.append(trip)
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: trip.id)
        return yamadoriTrips.first { $0.id == trip.id }
    }

    func updateYamadoriFind(
        id: UUID,
        displayName: String,
        status: YamadoriStatus,
        notes: String,
        latitude: Double?,
        longitude: Double?,
        speciesEstimate: String? = nil,
        genusID: UUID? = nil,
        speciesID: UUID? = nil,
        cultivarID: UUID? = nil,
        evaluationTrunk: String? = nil,
        evaluationNebari: String? = nil,
        evaluationMovement: String? = nil,
        evaluationTaper: String? = nil,
        evaluationBranches: String? = nil,
        evaluationHealth: String? = nil,
        evaluationAccessibility: String? = nil,
        evaluationDifficulty: String? = nil,
        evaluationOverall: String? = nil,
        collectionDate: Date? = nil,
        clearCollectionDate: Bool = false,
        collectionObservations: String? = nil,
        rootNotes: String? = nil,
        transportNotes: String? = nil,
        initialPlacement: String? = nil,
        initialRecoveryNotes: String? = nil,
        recoveryLocationNotes: String? = nil,
        recoveryCareNotes: String? = nil,
        establishmentAssessment: String? = nil
    ) {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == id }) else { return }
        guard yamadoriFinds[index].status.isUncollected else { return }
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard status.isUncollected else { return }

        var find = yamadoriFinds[index]
        let previousStatus = find.status
        find.displayName = trimmed
        find.status = status
        find.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        find.latitude = latitude
        find.longitude = longitude
        find.genusID = genusID
        find.speciesID = speciesID
        find.cultivarID = cultivarID
        if let speciesEstimate {
            let estimate = speciesEstimate.trimmingCharacters(in: .whitespacesAndNewlines)
            find.speciesEstimate = estimate.isEmpty ? nil : estimate
        }
        if let evaluationTrunk {
            find.evaluationTrunk = evaluationTrunk.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationNebari {
            find.evaluationNebari = evaluationNebari.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationMovement {
            find.evaluationMovement = evaluationMovement.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationTaper {
            find.evaluationTaper = evaluationTaper.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationBranches {
            find.evaluationBranches = evaluationBranches.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationHealth {
            find.evaluationHealth = evaluationHealth.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationAccessibility {
            find.evaluationAccessibility = evaluationAccessibility.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationDifficulty {
            find.evaluationDifficulty = evaluationDifficulty.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let evaluationOverall {
            find.evaluationOverall = evaluationOverall.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if clearCollectionDate {
            find.collectionDate = nil
        } else if let collectionDate {
            find.collectionDate = collectionDate
        }
        if let collectionObservations {
            find.collectionObservations = collectionObservations.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let rootNotes {
            find.rootNotes = rootNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let transportNotes {
            find.transportNotes = transportNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let initialPlacement {
            find.initialPlacement = initialPlacement.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let initialRecoveryNotes {
            find.initialRecoveryNotes = initialRecoveryNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let recoveryLocationNotes {
            find.recoveryLocationNotes = recoveryLocationNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let recoveryCareNotes {
            find.recoveryCareNotes = recoveryCareNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let establishmentAssessment {
            find.establishmentAssessment = establishmentAssessment.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        find.modifiedDate = .now
        if previousStatus != status {
            find.history.append(
                YamadoriHistoryEntry(
                    kind: .statusChanged,
                    date: .now,
                    note: "\(previousStatus.title) → \(status.title)"
                )
            )
        }
        yamadoriFinds[index] = find
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: id)
    }

    /// Adds another Find on an existing trip (status Scout).
    @discardableResult
    func addFind(onYamadoriID tripID: UUID, displayName: String = "") -> YamadoriFind? {
        guard yamadoriTrip(id: tripID) != nil else { return nil }
        let now = Date.now
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let code = YamadoriIDService.nextCode(existing: yamadoriFinds)
        let find = YamadoriFind(
            yamadoriID: tripID,
            yamadoriCode: code,
            displayName: trimmed,
            status: .scout,
            createdDate: now,
            modifiedDate: now,
            discoveryDate: now,
            history: [YamadoriHistoryEntry(kind: .created, date: now)]
        )
        yamadoriFinds.append(find)
        if let tripIndex = yamadoriTrips.firstIndex(where: { $0.id == tripID }) {
            yamadoriTrips[tripIndex].modifiedDate = now
        }
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: tripID)
        enqueueYamadoriFindCloudKitIfNeeded(id: find.id)
        return yamadoriFinds.first { $0.id == find.id }
    }

    /// Copies Find fields onto new Finds (Mac Duplicate Find). New YAM codes; no display name or photos.
    @discardableResult
    func duplicateYamadoriFind(id: UUID, count: Int = 1) -> [YamadoriFind] {
        guard let source = yamadoriFind(id: id) else { return [] }
        let copies = min(99, max(1, count))
        var created: [YamadoriFind] = []
        created.reserveCapacity(copies)
        let now = Date.now
        for _ in 0..<copies {
            let code = YamadoriIDService.nextCode(existing: yamadoriFinds + created)
            let observations = source.observations.map {
                YamadoriObservation(
                    date: $0.date,
                    text: $0.text,
                    category: $0.category,
                    imageIDs: []
                )
            }
            let status: YamadoriStatus = {
                switch source.status {
                case .transferred: return .collected
                case .abandoned, .archived: return .scout
                default: return source.status
                }
            }()
            let find = YamadoriFind(
                yamadoriID: source.yamadoriID,
                yamadoriCode: code,
                displayName: "",
                genusID: source.genusID,
                speciesID: source.speciesID,
                cultivarID: source.cultivarID,
                speciesEstimate: source.speciesEstimate,
                status: status,
                createdDate: now,
                modifiedDate: now,
                discoveryDate: source.discoveryDate ?? now,
                latitude: source.latitude,
                longitude: source.longitude,
                evaluationTrunk: source.evaluationTrunk,
                evaluationNebari: source.evaluationNebari,
                evaluationMovement: source.evaluationMovement,
                evaluationTaper: source.evaluationTaper,
                evaluationBranches: source.evaluationBranches,
                evaluationHealth: source.evaluationHealth,
                evaluationAccessibility: source.evaluationAccessibility,
                evaluationDifficulty: source.evaluationDifficulty,
                evaluationOverall: source.evaluationOverall,
                collectionDate: source.collectionDate,
                collectionObservations: source.collectionObservations,
                rootNotes: source.rootNotes,
                transportNotes: source.transportNotes,
                initialPlacement: source.initialPlacement,
                initialRecoveryNotes: source.initialRecoveryNotes,
                recoveryStartDate: source.recoveryStartDate,
                recoveryLocationNotes: source.recoveryLocationNotes,
                recoveryCareNotes: source.recoveryCareNotes,
                establishmentAssessment: source.establishmentAssessment,
                establishedDate: source.establishedDate,
                transferDate: nil,
                linkedTreeID: nil,
                transferNotes: "",
                primaryImageID: nil,
                imageIDs: [],
                observations: observations,
                history: [YamadoriHistoryEntry(kind: .created, date: now)],
                notes: source.notes
            )
            created.append(find)
        }
        yamadoriFinds.append(contentsOf: created)
        if let tripIndex = yamadoriTrips.firstIndex(where: { $0.id == source.yamadoriID }) {
            yamadoriTrips[tripIndex].modifiedDate = now
        }
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: source.yamadoriID)
        for find in created {
            enqueueYamadoriFindCloudKitIfNeeded(id: find.id)
        }
        return created
    }

    func updateYamadoriTrip(
        id: UUID,
        displayName: String,
        tripDate: Date?,
        latitude: Double? = nil,
        longitude: Double? = nil,
        updateCoordinates: Bool = false,
        locationDescription: String? = nil,
        countryRegion: String? = nil,
        permissionNotes: String? = nil,
        landOwnershipNotes: String? = nil,
        collectionWindowNotes: String? = nil,
        preparationNotes: String? = nil,
        equipmentNotes: String? = nil,
        collectionPlanNotes: String? = nil,
        preCollectionChecklist: [YamadoriChecklistItem]? = nil,
        collectionKitChecklist: [YamadoriChecklistItem]? = nil,
        notes: String? = nil
    ) {
        guard let index = yamadoriTrips.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        yamadoriTrips[index].displayName = trimmed
        yamadoriTrips[index].tripDate = tripDate
        if updateCoordinates {
            yamadoriTrips[index].latitude = latitude
            yamadoriTrips[index].longitude = longitude
        }
        if let locationDescription {
            yamadoriTrips[index].locationDescription = locationDescription
        }
        if let countryRegion {
            yamadoriTrips[index].countryRegion = countryRegion
        }
        if let permissionNotes {
            yamadoriTrips[index].permissionNotes = permissionNotes
        }
        if let landOwnershipNotes {
            yamadoriTrips[index].landOwnershipNotes = landOwnershipNotes
        }
        if let collectionWindowNotes {
            yamadoriTrips[index].collectionWindowNotes = collectionWindowNotes
        }
        if let preparationNotes {
            yamadoriTrips[index].preparationNotes = preparationNotes
        }
        if let equipmentNotes {
            yamadoriTrips[index].equipmentNotes = equipmentNotes
        }
        if let collectionPlanNotes {
            yamadoriTrips[index].collectionPlanNotes = collectionPlanNotes
        }
        if let preCollectionChecklist {
            yamadoriTrips[index].preCollectionChecklist = preCollectionChecklist
        }
        if let collectionKitChecklist {
            yamadoriTrips[index].collectionKitChecklist = collectionKitChecklist
        }
        if let notes {
            yamadoriTrips[index].notes = notes
        }
        yamadoriTrips[index].modifiedDate = .now
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: id)
    }

    /// Deletes the trip and all Finds on it (same as Mac). Linked Trees stay.
    func deleteYamadoriTrip(id: UUID) {
        guard yamadoriTrips.contains(where: { $0.id == id }) else { return }
        let tripFinds = yamadoriFinds.filter { $0.yamadoriID == id }
        let findImageIDs = tripFinds.flatMap(\.imageIDs)
        yamadoriFinds.removeAll { $0.yamadoriID == id }
        yamadoriTrips.removeAll { $0.id == id }
        for imageID in findImageIDs {
            discardImageAsset(id: imageID)
        }
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: id, deleted: true)
        for find in tripFinds {
            enqueueYamadoriFindCloudKitIfNeeded(id: find.id, deleted: true)
        }
    }

    /// Deletes one Find. The trip stays (same as Mac). Linked Trees stay.
    func deleteYamadoriFind(id: UUID) {
        guard let find = yamadoriFinds.first(where: { $0.id == id }) else { return }
        let imageIDs = find.imageIDs
        yamadoriFinds.removeAll { $0.id == id }
        if let tripIndex = yamadoriTrips.firstIndex(where: { $0.id == find.yamadoriID }) {
            yamadoriTrips[tripIndex].modifiedDate = .now
        }
        for imageID in imageIDs {
            discardImageAsset(id: imageID)
        }
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: find.yamadoriID)
        enqueueYamadoriFindCloudKitIfNeeded(id: id, deleted: true)
    }

    func updateYamadoriTripSite(id: UUID, latitude: Double?, longitude: Double?) {
        guard let index = yamadoriTrips.firstIndex(where: { $0.id == id }) else { return }
        yamadoriTrips[index].latitude = latitude
        yamadoriTrips[index].longitude = longitude
        yamadoriTrips[index].modifiedDate = .now
        persistAll()
        enqueueYamadoriTripCloudKitIfNeeded(id: id)
    }

    /// Move to My Trees — free-text Bonsai Name (A1). Find → Transferred.
    @discardableResult
    func moveYamadoriToMyTrees(
        findID: UUID,
        bonsaiName: String,
        nickname: String = "",
        locationID: UUID? = nil,
        transferNotes: String = "",
        copyImages: Bool = true
    ) -> Tree? {
        guard let findIndex = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return nil }
        var find = yamadoriFinds[findIndex]
        guard find.status.canTransferToTree else { return nil }
        guard let treeID = find.linkedTreeID,
              let treeIndex = trees.firstIndex(where: { $0.id == treeID })
        else { return nil }
        guard trees[treeIndex].yamadoriNursery else { return nil }

        let trimmedBonsai = bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedBonsai.isEmpty else { return nil }
        if let locationID {
            guard location(id: locationID) != nil else { return nil }
            trees[treeIndex].locationID = locationID
        }

        let trimmedNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTransfer = transferNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let now = Date.now

        trees[treeIndex].bonsaiName = trimmedBonsai
        trees[treeIndex].nickname = trimmedNickname
        trees[treeIndex].yamadoriNursery = false
        trees[treeIndex].modifiedDate = now
        if !trimmedTransfer.isEmpty {
            let prefix = trees[treeIndex].acquisitionNotes.isEmpty ? "" : "\n"
            trees[treeIndex].acquisitionNotes += "\(prefix)Moved to My Trees — \(trimmedTransfer)"
        }
        if copyImages {
            for imageID in find.imageIDs where !trees[treeIndex].imageIDs.contains(imageID) {
                trees[treeIndex].imageIDs.append(imageID)
            }
            if trees[treeIndex].primaryImageID == nil {
                trees[treeIndex].primaryImageID = find.primaryImageID ?? find.imageIDs.first
            }
        }

        find.status = .transferred
        find.transferDate = now
        find.transferNotes = trimmedTransfer
        find.modifiedDate = now
        find.history.append(
            YamadoriHistoryEntry(kind: .transferred, date: now, note: trimmedBonsai)
        )
        yamadoriFinds[findIndex] = find
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        return trees.first { $0.id == treeID }
    }

    func find(linkedToTreeID treeID: UUID) -> YamadoriFind? {
        yamadoriFinds.first { $0.linkedTreeID == treeID }
    }

    /// Mark Collected — Planned only. Creates a Yamadori Tree (nursery). Botanical name text only (A1).
    @discardableResult
    func markYamadoriCollected(
        findID: UUID,
        botanicalName: String,
        locationID: UUID,
        collectionNotes: String = "",
        copyImages: Bool = true
    ) -> Tree? {
        guard let findIndex = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return nil }
        var find = yamadoriFinds[findIndex]
        guard find.status == .planned else { return nil }
        if let existingID = find.linkedTreeID, let existing = tree(id: existingID) {
            return existing
        }
        let botanical = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !botanical.isEmpty else { return nil }
        guard location(id: locationID) != nil else { return nil }

        let now = Date.now
        let trip = yamadoriTrip(id: find.yamadoriID)
        var originNotes = "Collected as \(find.yamadoriCode)"
        let trimmedNotes = collectionNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNotes.isEmpty {
            originNotes += " — \(trimmedNotes)"
        }
        if let site = trip?.locationDescription, !site.isEmpty {
            originNotes += "\nWild site: \(site)"
        }

        let imageIDs = copyImages ? find.imageIDs : []
        let primaryImageID = copyImages ? find.primaryImageID : nil

        let tree = Tree(
            botanicalName: botanical,
            bonsaiName: find.yamadoriCode,
            locationID: locationID,
            sourceYamadoriID: find.id,
            yamadoriNursery: true,
            acquisitionDate: now,
            acquisitionNotes: originNotes,
            notes: find.notes,
            primaryImageID: primaryImageID,
            imageIDs: imageIDs
        )
        trees.append(tree)

        find.status = .collected
        find.collectionDate = now
        find.linkedTreeID = tree.id
        find.modifiedDate = now
        find.history.append(
            YamadoriHistoryEntry(kind: .collected, date: now, note: tree.bonsaiName)
        )
        yamadoriFinds[findIndex] = find
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        return trees.first { $0.id == tree.id }
    }

    /// Adds a JPEG original to a Find. Becomes primary only when the Find has none.
    @discardableResult
    func addPhoto(
        toFind findID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return nil }
        guard !jpegData.isEmpty else { return nil }

        let id = UUID()
        let now = Date.now
        let becomesPrimary = yamadoriFinds[index].primaryImageID == nil
        let asset = ImageAsset(
            id: id,
            fileName: fileName,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"),
            createdDate: now,
            modifiedDate: now,
            fileSize: Int64(jpegData.count),
            width: width,
            height: height,
            isPrimary: becomesPrimary,
            photoDate: now
        )
        imageAssets[id] = asset
        imageJPEGData[id] = jpegData
        if !yamadoriFinds[index].imageIDs.contains(id) {
            yamadoriFinds[index].imageIDs.append(id)
        }
        if becomesPrimary {
            yamadoriFinds[index].primaryImageID = id
        }
        yamadoriFinds[index].modifiedDate = now
        persistPhoto(asset, jpegData: jpegData)
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        return asset
    }

    func setPrimaryImage(findID: UUID, imageID: UUID) {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return }
        guard yamadoriFinds[index].imageIDs.contains(imageID) else { return }
        yamadoriFinds[index].primaryImageID = imageID
        yamadoriFinds[index].modifiedDate = .now
        for id in yamadoriFinds[index].imageIDs {
            guard var asset = imageAssets[id] else { continue }
            asset.isPrimary = (id == imageID)
            imageAssets[id] = asset
        }
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
    }

    func removePhoto(fromFind findID: UUID, imageID: UUID) {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return }
        guard yamadoriFinds[index].imageIDs.contains(imageID) else { return }
        yamadoriFinds[index].imageIDs.removeAll { $0 == imageID }
        if yamadoriFinds[index].primaryImageID == imageID {
            yamadoriFinds[index].primaryImageID = yamadoriFinds[index].imageIDs.first
        }
        yamadoriFinds[index].modifiedDate = .now
        discardImageAsset(id: imageID)
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
    }

    /// Adds a field observation (text + date). Category unused on mobile (A1).
    @discardableResult
    func addYamadoriObservation(findID: UUID, text: String, date: Date = .now) -> YamadoriObservation? {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let observation = YamadoriObservation(date: date, text: trimmed, category: "")
        yamadoriFinds[index].observations.append(observation)
        yamadoriFinds[index].history.append(
            YamadoriHistoryEntry(kind: .observationAdded, date: date, note: String(trimmed.prefix(80)))
        )
        yamadoriFinds[index].modifiedDate = .now
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        return observation
    }

    /// Removes one observation from a Find.
    func removeYamadoriObservation(findID: UUID, observationID: UUID) {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return }
        guard yamadoriFinds[index].observations.contains(where: { $0.id == observationID }) else { return }
        yamadoriFinds[index].observations.removeAll { $0.id == observationID }
        yamadoriFinds[index].modifiedDate = .now
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
    }

    /// Abandon from Scout/Planned; Archive from Abandoned only (B1).
    @discardableResult
    func setYamadoriFindStatus(findID: UUID, to status: YamadoriStatus, note: String = "") -> YamadoriFind? {
        guard let index = yamadoriFinds.firstIndex(where: { $0.id == findID }) else { return nil }
        let previous = yamadoriFinds[index].status
        let allowed: Bool
        switch (previous, status) {
        case (.scout, .abandoned), (.planned, .abandoned):
            allowed = true
        case (.abandoned, .archived):
            allowed = true
        default:
            allowed = false
        }
        guard allowed else { return nil }

        let now = Date.now
        yamadoriFinds[index].status = status
        yamadoriFinds[index].modifiedDate = now
        let historyKind: YamadoriHistoryEntry.Kind = status == .archived ? .archived : .abandoned
        yamadoriFinds[index].history.append(
            YamadoriHistoryEntry(
                kind: historyKind,
                date: now,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        )
        persistAll()
        enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        return yamadoriFinds[index]
    }

    // MARK: - Seeds

    var orderedSeedBatches: [SeedBatch] {
        seedBatches.sorted {
            if $0.updatedAt != $1.updatedAt { return $0.updatedAt > $1.updatedAt }
            return $0.batchCode.localizedStandardCompare($1.batchCode) == .orderedAscending
        }
    }

    var activeSeedBatchCount: Int {
        seedBatches.filter { $0.stage.isActive }.count
    }

    func seedBatch(id: UUID) -> SeedBatch? {
        seedBatches.first { $0.id == id }
    }

    /// Creates a Planned seed batch. Prefer catalog ``speciesID`` (Mac New Seed Batch).
    @discardableResult
    func addSeedBatch(
        name: String,
        species: String,
        nickname: String = "",
        speciesID: UUID? = nil,
        initialSeedCount: Int = 0,
        source: String = "",
        seedYear: Int? = nil,
        locationID: UUID? = nil,
        notes: String = ""
    ) -> SeedBatch? {
        let beforeSeedBatchesForCloudKit = seedBatches
        let botanical = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let speciesText = species.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !botanical.isEmpty else { return nil }
        let year = seedYear ?? Calendar.current.component(.year, from: .now)
        let code = nextSeedBatchCode(botanicalName: botanical, year: year)
        let now = Date.now
        let count = max(0, initialSeedCount)
        let resolvedSpeciesID = speciesID
            ?? stratificationProfile(matchingScientificName: botanical)?.speciesID
            ?? UUID()
        let batch = SeedBatch(
            batchCode: code,
            speciesID: resolvedSpeciesID,
            botanicalName: botanical,
            nickname: nickname.trimmingCharacters(in: .whitespacesAndNewlines),
            commonName: speciesText,
            source: source.trimmingCharacters(in: .whitespacesAndNewlines),
            acquisitionDate: now,
            seedYear: year,
            initialSeedCount: count,
            stage: .planned,
            locationID: locationID,
            events: [SeedBatchEvent(date: now, kind: .created)],
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: now,
            updatedAt: now
        )
        seedBatches.append(batch)
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return seedBatches.first { $0.id == batch.id }
    }

    /// Stratification catalog profile for a batch (Mac SeedStratificationCatalogService).
    func stratificationProfile(for batch: SeedBatch) -> SpeciesStratificationProfile? {
        stratificationProfile(speciesID: batch.speciesID)
            ?? stratificationProfile(matchingScientificName: batch.botanicalName)
    }

    func stratificationProfile(speciesID: UUID) -> SpeciesStratificationProfile? {
        SeedStratificationCatalogData.all.first { $0.speciesID == speciesID }
    }

    func stratificationProfile(matchingScientificName name: String) -> SpeciesStratificationProfile? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return SeedStratificationCatalogData.all.first {
            $0.scientificName.caseInsensitiveCompare(trimmed) == .orderedSame
        }
    }

    func matchingStratificationProfiles(search: String) -> [SpeciesStratificationProfile] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard query.count >= 2 else { return [] }
        return SeedStratificationCatalogData.all.filter { $0.searchText.contains(query) }
    }

    /// Catalog + Trees botanical names for New Seed Batch (same as Mac).
    func matchingSeedSpeciesChoices(search: String) -> [SeedSpeciesChoice] {
        SeedSpeciesSearch.matches(
            search: search,
            catalogProfiles: SeedStratificationCatalogData.all,
            treeBotanicals: trees.map {
                (scientificName: $0.botanicalName, commonName: $0.nickname, speciesID: $0.speciesID)
            }
        )
    }

    /// Mac Start Stratification — builds treatment phases from the catalog.
    @discardableResult
    func startSeedBatchStratification(
        id: UUID,
        mediumDescription: String = "",
        locationID: UUID? = nil,
        soilMixID: UUID? = nil,
        notes: String = ""
    ) -> SeedBatch? {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return nil }
        let stage = seedBatches[index].stage
        guard stage == .planned || stage == .readyToSow else { return nil }
        guard let profile = stratificationProfile(for: seedBatches[index]) else { return nil }

        let treatmentSteps = profile.treatmentPhasesForStart
        let now = Date.now
        let trimmedMedium = mediumDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let phaseMedium = trimmedMedium.isEmpty ? trimmedNotes : trimmedMedium

        if treatmentSteps.isEmpty || profile.treatmentType == .none {
            seedBatches[index].stage = .readyToSow
            seedBatches[index].events.append(
                SeedBatchEvent(
                    date: now,
                    kind: .noteAdded,
                    notes: "Species profile indicates no pretreatment normally required — ready to sow."
                )
            )
            seedBatches[index].updatedAt = now
            persistAll()
            enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
            return seedBatches[index]
        }

        var phases: [SeedBatchTreatmentPhase] = []
        for step in treatmentSteps {
            let suggested = SpeciesStratificationProfile.suggestedMidpointDays(
                minDays: step.durationMinDays,
                maxDays: step.durationMaxDays
            ) ?? step.durationMinDays ?? step.durationMaxDays
            var phase = SeedBatchTreatmentPhase(
                order: step.order,
                phaseType: step.type,
                recommendedTemperatureMin: step.temperatureMin,
                recommendedTemperatureMax: step.temperatureMax,
                recommendedDurationMinDays: step.durationMinDays,
                recommendedDurationMaxDays: step.durationMaxDays,
                selectedDurationDays: suggested,
                mediumDescription: phaseMedium,
                soilMixID: soilMixID,
                notes: step.notes
            )
            phases.append(phase)
        }
        guard !phases.isEmpty else { return nil }

        phases[0].startedAt = now
        if let days = phases[0].selectedDurationDays {
            phases[0].targetEndAt = Calendar.current.date(byAdding: .day, value: days, to: now)
        }

        seedBatches[index].treatmentPhases = phases
        seedBatches[index].currentTreatmentPhaseIndex = 0
        seedBatches[index].stage = .stratifying
        seedBatches[index].stratifiedSeedCount = seedBatches[index].viableSeedCount
        if let locationID {
            seedBatches[index].locationID = locationID
        }
        if let soilMixID {
            seedBatches[index].soilMixID = soilMixID
        }
        var eventParts = [phases[0].phaseType.title]
        if !trimmedMedium.isEmpty { eventParts.append(trimmedMedium) }
        if !trimmedNotes.isEmpty, trimmedNotes != trimmedMedium { eventParts.append(trimmedNotes) }
        seedBatches[index].events.append(
            SeedBatchEvent(
                date: now,
                kind: .stratificationStarted,
                quantity: seedBatches[index].stratifiedSeedCount,
                notes: eventParts.joined(separator: " — "),
                locationID: seedBatches[index].locationID,
                soilMixID: soilMixID
            )
        )
        seedBatches[index].updatedAt = now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return seedBatches[index]
    }

    /// Skip pretreatment — Ready to Sow (Mac).
    @discardableResult
    func skipSeedBatchToReadyToSow(id: UUID) -> SeedBatch? {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return nil }
        guard seedBatches[index].stage == .planned else { return nil }
        seedBatches[index].stage = .readyToSow
        seedBatches[index].events.append(
            SeedBatchEvent(date: .now, kind: .noteAdded, notes: "Skipped stratification — ready to sow.")
        )
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return seedBatches[index]
    }

    /// Complete current treatment phase; advances to next or Ready to Sow (Mac).
    @discardableResult
    func completeSeedBatchTreatmentPhase(id: UUID, notes: String = "") -> SeedBatch? {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return nil }
        guard seedBatches[index].stage == .stratifying,
              seedBatches[index].treatmentPhases.indices.contains(seedBatches[index].currentTreatmentPhaseIndex)
        else { return nil }

        let now = Date.now
        let phaseIndex = seedBatches[index].currentTreatmentPhaseIndex
        seedBatches[index].treatmentPhases[phaseIndex].completedAt = now
        let phaseTitle = seedBatches[index].treatmentPhases[phaseIndex].phaseType.title
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        seedBatches[index].events.append(
            SeedBatchEvent(
                date: now,
                kind: .stratificationCompleted,
                notes: trimmed.isEmpty ? "Completed \(phaseTitle)" : trimmed
            )
        )

        let nextIndex = phaseIndex + 1
        if nextIndex < seedBatches[index].treatmentPhases.count {
            seedBatches[index].currentTreatmentPhaseIndex = nextIndex
            seedBatches[index].treatmentPhases[nextIndex].startedAt = now
            if let days = seedBatches[index].treatmentPhases[nextIndex].selectedDurationDays {
                seedBatches[index].treatmentPhases[nextIndex].targetEndAt =
                    Calendar.current.date(byAdding: .day, value: days, to: now)
            }
            seedBatches[index].events.append(
                SeedBatchEvent(
                    date: now,
                    kind: .stratificationStarted,
                    notes: "Started \(seedBatches[index].treatmentPhases[nextIndex].phaseType.title)"
                )
            )
        } else {
            seedBatches[index].stage = .readyToSow
        }
        seedBatches[index].updatedAt = now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return seedBatches[index]
    }

    /// Active batches needing attention today (phase end due / overdue, or Planned).
    func seedBatchesDueToday() -> [SeedBatch] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: .now)
        return orderedSeedBatches.filter { batch in
            guard batch.stage.isActive else { return false }
            if batch.stage == .planned { return true }
            guard batch.stage == .stratifying,
                  let end = batch.currentPhase?.targetEndAt
            else { return false }
            return cal.startOfDay(for: end) <= start
        }
    }

    /// Stratifying batches with a future phase end (Mac Upcoming).
    func seedBatchesUpcoming() -> [SeedBatch] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: .now)
        return orderedSeedBatches.filter { batch in
            guard batch.stage == .stratifying,
                  let end = batch.currentPhase?.targetEndAt
            else { return false }
            return cal.startOfDay(for: end) > start
        }
    }

    func updateSeedBatch(
        id: UUID,
        name: String,
        species: String,
        nickname: String = "",
        stage: SeedBatchStage,
        notes: String,
        soilMixID: UUID?,
        source: String? = nil,
        seedYear: Int? = nil,
        locationID: UUID? = nil,
        containerDescription: String? = nil,
        initialSeedCount: Int? = nil,
        viableSeedCount: Int? = nil,
        sownSeedCount: Int? = nil,
        germinatedSeedCount: Int? = nil,
        survivingSeedlingCount: Int? = nil,
        selectedTreeCount: Int? = nil
    ) {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return }
        let botanical = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !botanical.isEmpty else { return }
        seedBatches[index].botanicalName = botanical
        seedBatches[index].nickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        seedBatches[index].commonName = species.trimmingCharacters(in: .whitespacesAndNewlines)
        seedBatches[index].stage = stage
        seedBatches[index].notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        seedBatches[index].soilMixID = soilMixID
        if let source {
            seedBatches[index].source = source.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let seedYear {
            seedBatches[index].seedYear = seedYear
        }
        if let locationID {
            seedBatches[index].locationID = locationID
        }
        // Explicit nil clears location when caller passes Optional.none via overload below.
        if let containerDescription {
            seedBatches[index].containerDescription = containerDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let initialSeedCount {
            seedBatches[index].initialSeedCount = max(0, initialSeedCount)
        }
        if let viableSeedCount {
            seedBatches[index].viableSeedCount = max(0, viableSeedCount)
        }
        if let sownSeedCount {
            seedBatches[index].sownSeedCount = max(0, sownSeedCount)
        }
        if let germinatedSeedCount {
            seedBatches[index].germinatedSeedCount = max(0, germinatedSeedCount)
        }
        if let survivingSeedlingCount {
            seedBatches[index].survivingSeedlingCount = max(0, survivingSeedlingCount)
        }
        if let selectedTreeCount {
            seedBatches[index].selectedTreeCount = max(0, selectedTreeCount)
        }
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
    }

    /// Sets or clears location independently of other optional fields.
    func setSeedBatchLocation(id: UUID, locationID: UUID?) {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return }
        seedBatches[index].locationID = locationID
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
    }

    /// Advances along Planned → … → Developing. Returns new stage.
    @discardableResult
    func advanceSeedBatchStage(id: UUID) -> SeedBatchStage? {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return nil }
        guard let next = seedBatches[index].stage.nextActiveStage else { return nil }
        seedBatches[index].stage = next
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return next
    }

    /// Marks a batch Failed (Mac Seed Work action).
    @discardableResult
    func markSeedBatchFailed(id: UUID, notes: String = "") -> Bool {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return false }
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        seedBatches[index].stage = .failed
        seedBatches[index].events.append(
            SeedBatchEvent(date: .now, kind: .failed, notes: trimmed.isEmpty ? "Marked failed by grower" : trimmed)
        )
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return true
    }

    /// Records sowing counts and moves to Sown when still Planned / Stratifying / Ready to Sow.
    @discardableResult
    func recordSeedBatchSowing(
        id: UUID,
        sownCount: Int,
        soilMixID: UUID?,
        locationID: UUID?,
        containerDescription: String
    ) -> Bool {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return false }
        guard sownCount > 0 else { return false }
        seedBatches[index].sownSeedCount = sownCount
        if let soilMixID {
            seedBatches[index].soilMixID = soilMixID
        }
        if let locationID {
            seedBatches[index].locationID = locationID
        }
        let container = containerDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        if !container.isEmpty {
            seedBatches[index].containerDescription = container
        }
        switch seedBatches[index].stage {
        case .planned, .stratifying, .readyToSow:
            seedBatches[index].stage = .sown
        default:
            break
        }
        seedBatches[index].events.append(
            SeedBatchEvent(
                date: .now,
                kind: .seedsSown,
                quantity: sownCount,
                locationID: locationID ?? seedBatches[index].locationID,
                soilMixID: soilMixID ?? seedBatches[index].soilMixID
            )
        )
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return true
    }

    /// Updates germination count and moves toward Germinating when appropriate.
    @discardableResult
    func recordSeedBatchGermination(id: UUID, germinatedCount: Int) -> Bool {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return false }
        guard germinatedCount >= 0 else { return false }
        seedBatches[index].germinatedSeedCount = germinatedCount
        if seedBatches[index].stage == .sown, germinatedCount > 0 {
            seedBatches[index].stage = .germinating
        }
        seedBatches[index].events.append(
            SeedBatchEvent(date: .now, kind: .germinationCountUpdated, quantity: germinatedCount)
        )
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return true
    }

    /// Updates surviving seedling count (Mac Update Survival).
    @discardableResult
    func updateSeedBatchSurvival(id: UUID, survivingCount: Int) -> Bool {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return false }
        guard survivingCount >= 0 else { return false }
        let previous = seedBatches[index].survivingSeedlingCount
        let lost = previous - survivingCount
        seedBatches[index].survivingSeedlingCount = survivingCount
        if [.germinating, .sown].contains(seedBatches[index].stage), survivingCount > 0 {
            seedBatches[index].stage = .seedling
        }
        if lost > 0 {
            seedBatches[index].events.append(
                SeedBatchEvent(date: .now, kind: .seedlingLoss, quantity: lost)
            )
        } else {
            seedBatches[index].events.append(
                SeedBatchEvent(date: .now, kind: .noteAdded, quantity: survivingCount, notes: "Survival updated")
            )
        }
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return true
    }

    /// Selects seedlings for development (Mac Separate Seedlings).
    @discardableResult
    func separateSeedBatchSeedlings(id: UUID, selectCount: Int) -> Bool {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return false }
        guard selectCount > 0 else { return false }
        guard selectCount <= seedBatches[index].survivingSeedlingCount else { return false }
        seedBatches[index].selectedTreeCount += selectCount
        seedBatches[index].survivingSeedlingCount -= selectCount
        seedBatches[index].stage = .developing
        seedBatches[index].events.append(
            SeedBatchEvent(
                date: .now,
                kind: .seedlingSeparated,
                quantity: selectCount,
                notes: "\(selectCount) selected for bonsai development; \(seedBatches[index].survivingSeedlingCount) remain in batch."
            )
        )
        seedBatches[index].updatedAt = .now
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
        return true
    }

    // MARK: - Pots

    var orderedPots: [Pot] {
        pots.sorted {
            displayName(for: $0).localizedStandardCompare(displayName(for: $1)) == .orderedAscending
        }
    }

    var availablePots: [Pot] {
        orderedPots.filter { $0.status.isNormallyAvailable }
    }

    func pot(id: UUID) -> Pot? {
        pots.first { $0.id == id }
    }

    func pot(linkedToTreeID treeID: UUID) -> Pot? {
        if let pot = pots.first(where: { $0.linkedTreeID == treeID }) {
            return pot
        }
        if let potID = tree(id: treeID)?.currentPotID {
            return pot(id: potID)
        }
        return nil
    }

    func displayName(for pot: Pot) -> String {
        let trimmed = pot.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        if let typeID = pot.potTypeID,
           let typeName = orderedPotTypes.first(where: { $0.id == typeID })?.name
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !typeName.isEmpty {
            return typeName
        }
        let shape = pot.shape.trimmingCharacters(in: .whitespacesAndNewlines)
        if !shape.isEmpty { return shape }
        return "Untitled Pot"
    }

    @discardableResult
    func addPot(
        name: String = "",
        potTypeID: UUID? = nil,
        brandID: UUID? = nil,
        makerID: UUID? = nil,
        material: String = "",
        color: String = "",
        shape: String = "",
        frostResistance: PotFrostResistance = .unknown,
        notes: String = ""
    ) -> Pot? {
        let now = Date.now
        let pot = Pot(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            potTypeID: potTypeID,
            brandID: brandID,
            makerID: makerID,
            material: material.trimmingCharacters(in: .whitespacesAndNewlines),
            color: color.trimmingCharacters(in: .whitespacesAndNewlines),
            shape: shape.trimmingCharacters(in: .whitespacesAndNewlines),
            frostResistance: frostResistance,
            status: .available,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            history: [PotHistoryEntry(kind: .created, date: now)],
            createdDate: now,
            modifiedDate: now
        )
        pots.append(pot)
        persistAll()
        enqueuePotCloudKitIfNeeded(id: pot.id)
        return pots.first { $0.id == pot.id }
    }

    // MARK: - Tree Projects (design / forest — Mac Projects)

    func treeProject(id: UUID) -> TreeProject? {
        treeProjects.first { $0.id == id }
    }

    func orderedTreeProjects(status: TreeProjectStatus) -> [TreeProject] {
        treeProjects
            .filter { $0.status == status }
            .sorted {
                if $0.modifiedDate != $1.modifiedDate { return $0.modifiedDate > $1.modifiedDate }
                return $0.displayTitle.localizedStandardCompare($1.displayTitle) == .orderedAscending
            }
    }

    @discardableResult
    func addTreeProject(
        title: String,
        goalNotes: String = "",
        purpose: TreeProjectPurpose? = nil,
        styleID: UUID? = nil,
        treeID: UUID? = nil
    ) -> TreeProject? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var project = TreeProject(
            title: trimmed,
            goalNotes: goalNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            purpose: purpose,
            styleID: styleID,
            treeIDs: treeID.map { [$0] } ?? []
        )
        if let treeID, let tree = tree(id: treeID) {
            if project.styleID == nil { project.styleID = tree.styleID }
            project.genusID = tree.genusID
            project.speciesID = tree.speciesID
            project.cultivarID = tree.cultivarID
            if !tree.projectIDs.contains(project.id) {
                if let index = trees.firstIndex(where: { $0.id == treeID }) {
                    trees[index].projectIDs.append(project.id)
                    trees[index].modifiedDate = .now
                }
            }
        }
        if let code = allocateTreeProjectCode(for: project) {
            project.projectCode = code
        }
        treeProjects.append(project)
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: project.id)
        return treeProjects.first { $0.id == project.id }
    }

    func updateTreeProject(_ project: TreeProject) {
        guard let index = treeProjects.firstIndex(where: { $0.id == project.id }) else { return }
        var updated = project
        updated.modifiedDate = .now
        if updated.projectCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let code = allocateTreeProjectCode(for: updated) {
            updated.projectCode = code
        }
        let previousStyle = treeProjects[index].styleID
        treeProjects[index] = updated
        if updated.styleID != previousStyle, updated.treeIDs.count == 1,
           let treeID = updated.treeIDs.first,
           let treeIndex = trees.firstIndex(where: { $0.id == treeID }) {
            trees[treeIndex].styleID = updated.styleID
            trees[treeIndex].modifiedDate = .now
        }
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: updated.id)
    }

    func linkTreeToProject(projectID: UUID, treeID: UUID) {
        guard let index = treeProjects.firstIndex(where: { $0.id == projectID }) else { return }
        guard treeProjects[index].status == .active else { return }
        guard tree(id: treeID) != nil else { return }
        if !treeProjects[index].treeIDs.contains(treeID) {
            treeProjects[index].treeIDs.append(treeID)
        }
        if let treeIndex = trees.firstIndex(where: { $0.id == treeID }) {
            if !trees[treeIndex].projectIDs.contains(projectID) {
                trees[treeIndex].projectIDs.append(projectID)
            }
            if treeProjects[index].styleID == nil {
                treeProjects[index].styleID = trees[treeIndex].styleID
            }
            if treeProjects[index].genusID == nil {
                treeProjects[index].genusID = trees[treeIndex].genusID
            }
            if treeProjects[index].speciesID == nil {
                treeProjects[index].speciesID = trees[treeIndex].speciesID
            }
            if treeProjects[index].cultivarID == nil {
                treeProjects[index].cultivarID = trees[treeIndex].cultivarID
            }
            trees[treeIndex].modifiedDate = .now
        }
        treeProjects[index].modifiedDate = .now
        if treeProjects[index].projectCode.isEmpty,
           let code = allocateTreeProjectCode(for: treeProjects[index]) {
            treeProjects[index].projectCode = code
        }
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
    }

    func unlinkTreeFromProject(projectID: UUID, treeID: UUID) {
        guard let index = treeProjects.firstIndex(where: { $0.id == projectID }) else { return }
        guard treeProjects[index].status == .active else { return }
        treeProjects[index].treeIDs.removeAll { $0 == treeID }
        treeProjects[index].modifiedDate = .now
        if let treeIndex = trees.firstIndex(where: { $0.id == treeID }) {
            trees[treeIndex].projectIDs.removeAll { $0 == projectID }
            trees[treeIndex].modifiedDate = .now
        }
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
    }

    func discardTreeProject(id: UUID) {
        guard let index = treeProjects.firstIndex(where: { $0.id == id }) else { return }
        guard treeProjects[index].status == .active else { return }
        treeProjects[index].status = .discarded
        treeProjects[index].discardedDate = .now
        treeProjects[index].modifiedDate = .now
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: id)
    }

    /// Move to Tree — one linked tree keeps its name; several merge into a new PRJ tree (Mac BA1).
    @discardableResult
    func moveTreeProjectToTree(id: UUID) throws -> Tree {
        guard let projectIndex = treeProjects.firstIndex(where: { $0.id == id }) else {
            throw TreeProjectMoveError.notFound
        }
        var project = treeProjects[projectIndex]
        guard project.status == .active else {
            throw TreeProjectMoveError.notActive
        }
        let linked = project.treeIDs.compactMap { tree(id: $0) }
        guard !linked.isEmpty else {
            throw TreeProjectMoveError.noLinkedTrees
        }

        let result: Tree
        if linked.count == 1, let only = linked.first {
            result = finishSingleTreeProject(project: &project, tree: only)
        } else {
            result = try finishMergeTreeProject(project: &project, sources: linked)
        }

        project.status = .finished
        project.finishedDate = .now
        project.resultTreeID = result.id
        project.modifiedDate = .now
        if let resultIndex = trees.firstIndex(where: { $0.id == result.id }),
           !trees[resultIndex].projectIDs.contains(project.id) {
            trees[resultIndex].projectIDs.append(project.id)
            trees[resultIndex].modifiedDate = .now
        }
        treeProjects[projectIndex] = project
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: project.id)
        guard let saved = trees.first(where: { $0.id == result.id }) else {
            throw TreeProjectMoveError.createFailed
        }
        return saved
    }

    private func finishSingleTreeProject(project: inout TreeProject, tree: Tree) -> Tree {
        var updated = tree
        if !updated.projectIDs.contains(project.id) {
            updated.projectIDs.append(project.id)
        }
        var seen = Set(updated.imageIDs)
        for imageID in project.imageIDs where seen.insert(imageID).inserted {
            updated.imageIDs.append(imageID)
        }
        if updated.primaryImageID == nil {
            updated.primaryImageID = project.imageIDs.first ?? updated.imageIDs.first
        }
        if updated.styleID == nil {
            updated.styleID = project.styleID
        }
        let plan = project.planStepsSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let legacy = project.shapingPlan.trimmingCharacters(in: .whitespacesAndNewlines)
        let planBlock: String = {
            if !plan.isEmpty { return "Project plan:\n\(plan)" }
            if !legacy.isEmpty { return "Project shaping plan:\n\(legacy)" }
            return ""
        }()
        if !planBlock.isEmpty {
            if updated.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                updated.notes = planBlock
            } else if !updated.notes.contains(planBlock) {
                updated.notes += "\n\n" + planBlock
            }
        }
        let note = "Finished project \(project.displayTitle)"
            + (project.projectCode.isEmpty ? "" : " (\(project.projectCode))")
            + "."
        if updated.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            updated.notes = note
        } else if !updated.notes.contains(note) {
            updated.notes += "\n\n" + note
        }
        updated.modifiedDate = .now
        if let treeIndex = trees.firstIndex(where: { $0.id == updated.id }) {
            trees[treeIndex] = updated
        }
        return updated
    }

    private func finishMergeTreeProject(project: inout TreeProject, sources: [Tree]) throws -> Tree {
        let botanical = resolveTreeProjectBotanical(project: project, sources: sources)
        guard let genusID = botanical.genusID,
              let speciesID = botanical.speciesID,
              let genusName = botanical.genusName,
              let speciesName = botanical.speciesName
        else {
            throw TreeProjectMoveError.speciesRequired
        }

        var code = project.projectCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if code.isEmpty {
            code = ProjectCodeService.nextCode(
                genusName: genusName,
                speciesName: speciesName,
                cultivarName: botanical.cultivarName,
                existing: treeProjects
            )
            guard !code.isEmpty else {
                throw TreeProjectMoveError.speciesRequired
            }
            project.projectCode = code
        }

        guard let mergeMethodID = mergedDisposalMethodID() else {
            throw TreeProjectMoveError.mergeMethodMissing
        }

        let locationID = sources.map(\.locationID).first
            ?? sources.compactMap(\.homeLocationID).first
        guard let locationID else {
            throw TreeProjectMoveError.locationRequired
        }

        let sourceNames = sources.map(\.bonsaiName).filter { !$0.isEmpty }
        let historySummary = sources.map { source in
            var line = "• \(source.bonsaiName)"
            let botanicalName = source.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !botanicalName.isEmpty { line += " — \(botanicalName)" }
            let notes = source.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if !notes.isEmpty { line += "\n  \(notes)" }
            let known = source.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
            if !known.isEmpty { line += "\n  History: \(known)" }
            return line
        }.joined(separator: "\n")

        var imageIDs = sources.flatMap(\.imageIDs)
        imageIDs.append(contentsOf: project.imageIDs)
        var seen = Set<UUID>()
        imageIDs = imageIDs.filter { seen.insert($0).inserted }
        let primary = sources.compactMap(\.primaryImageID).first
            ?? project.imageIDs.first
            ?? imageIDs.first

        let now = Date.now
        var mergeNotes = "Merged project \(project.displayTitle) (\(code)). Sources: \(sourceNames.joined(separator: ", "))."
        let plan = project.planStepsSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let legacy = project.shapingPlan.trimmingCharacters(in: .whitespacesAndNewlines)
        if !plan.isEmpty {
            mergeNotes += "\n\nProject plan:\n\(plan)"
        } else if !legacy.isEmpty {
            mergeNotes += "\n\nProject shaping plan:\n\(legacy)"
        }

        let botanicalName = TreeNamingService.makeBotanicalName(
            genus: genusName,
            species: speciesName,
            cultivar: botanical.cultivarName
        )
        guard let created = createTree(
            botanicalName: botanicalName,
            nickname: "",
            bonsaiName: code,
            locationID: locationID,
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: botanical.cultivarID,
            styleID: project.styleID ?? sources.compactMap(\.styleID).first,
            homeLocationID: sources.compactMap(\.homeLocationID).first ?? locationID,
            winterLocationID: sources.compactMap(\.winterLocationID).first,
            propagation: sources.first?.propagation,
            acquisitionDate: sources.compactMap(\.acquisitionDate).min() ?? now,
            acquisitionNotes: "Created from project \(code)."
        ) else {
            throw TreeProjectMoveError.createFailed
        }

        if let createdIndex = trees.firstIndex(where: { $0.id == created.id }) {
            trees[createdIndex].notes = mergeNotes
            trees[createdIndex].knownHistory = "Merged from:\n\(historySummary)"
            trees[createdIndex].primaryImageID = primary
            trees[createdIndex].imageIDs = imageIDs
            trees[createdIndex].projectIDs = [project.id]
            trees[createdIndex].modifiedDate = now
        }

        for source in sources {
            guard let sourceIndex = trees.firstIndex(where: { $0.id == source.id }) else { continue }
            trees[sourceIndex].disposalMethodID = mergeMethodID
            trees[sourceIndex].disposalDate = now
            trees[sourceIndex].disposalPartyName = code
            let mergeNote = "Merged to new tree \(code)."
            let existing = trees[sourceIndex].disposalNotes.trimmingCharacters(in: .whitespacesAndNewlines)
            trees[sourceIndex].disposalNotes = existing.isEmpty ? mergeNote : existing + "\n" + mergeNote
            if !trees[sourceIndex].projectIDs.contains(project.id) {
                trees[sourceIndex].projectIDs.append(project.id)
            }
            trees[sourceIndex].modifiedDate = now
        }

        return trees.first { $0.id == created.id } ?? created
    }

    private struct TreeProjectBotanicalResolution {
        var genusID: UUID?
        var speciesID: UUID?
        var cultivarID: UUID?
        var genusName: String?
        var speciesName: String?
        var cultivarName: String?
    }

    private func resolveTreeProjectBotanical(
        project: TreeProject,
        sources: [Tree]
    ) -> TreeProjectBotanicalResolution {
        let genusID = project.genusID ?? sources.compactMap(\.genusID).first
        let speciesID = project.speciesID ?? sources.compactMap(\.speciesID).first
        let cultivarID = project.cultivarID ?? sources.compactMap(\.cultivarID).first
        let genusName = genusID.flatMap { id in GenusPreviewData.all.first { $0.id == id }?.name }
        let species = speciesID.flatMap { id in SpeciesPreviewData.all.first { $0.id == id } }
        let speciesName = species.map { $0.epithet.isEmpty ? $0.name : $0.epithet }
        let cultivarName = cultivarID.flatMap { id in CultivarPreviewData.all.first { $0.id == id }?.name }
        return TreeProjectBotanicalResolution(
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: cultivarID,
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: cultivarName
        )
    }

    private func mergedDisposalMethodID() -> UUID? {
        referenceCatalog.disposalMethods.first {
            $0.outcome == .merged
                || $0.name.caseInsensitiveCompare("Merged to new tree") == .orderedSame
        }?.id
    }

    func saveTreeProjectPlanStep(projectID: UUID, step: TreeProjectPlanStep, isNew: Bool) {
        guard let index = treeProjects.firstIndex(where: { $0.id == projectID }) else { return }
        guard treeProjects[index].status == .active else { return }
        if isNew {
            var next = step
            next.sortOrder = (treeProjects[index].planSteps.map(\.sortOrder).max() ?? -1) + 1
            treeProjects[index].planSteps.append(next)
        } else if let stepIndex = treeProjects[index].planSteps.firstIndex(where: { $0.id == step.id }) {
            treeProjects[index].planSteps[stepIndex] = step
        }
        treeProjects[index].modifiedDate = .now
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
    }

    func deleteTreeProjectPlanStep(projectID: UUID, stepID: UUID) {
        guard let index = treeProjects.firstIndex(where: { $0.id == projectID }) else { return }
        treeProjects[index].planSteps.removeAll { $0.id == stepID }
        treeProjects[index].modifiedDate = .now
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
    }

    func toggleTreeProjectPlanStepDone(projectID: UUID, stepID: UUID) {
        guard let projectIndex = treeProjects.firstIndex(where: { $0.id == projectID }) else { return }
        guard treeProjects[projectIndex].status == .active else { return }
        guard let stepIndex = treeProjects[projectIndex].planSteps.firstIndex(where: { $0.id == stepID }) else {
            return
        }
        let current = treeProjects[projectIndex].planSteps[stepIndex].status
        treeProjects[projectIndex].planSteps[stepIndex].status = current == .done ? .planned : .done
        treeProjects[projectIndex].modifiedDate = .now
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
    }

    /// Inspiration photos are the project hero (Mac). Newest is shown first.
    @discardableResult
    func addPhoto(
        toTreeProject projectID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String,
        inspiration: Bool = true
    ) -> ImageAsset? {
        guard let index = treeProjects.firstIndex(where: { $0.id == projectID }) else { return nil }
        guard treeProjects[index].status == .active else { return nil }
        guard !jpegData.isEmpty else { return nil }

        let id = UUID()
        let now = Date.now
        let asset = ImageAsset(
            id: id,
            fileName: fileName,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"),
            createdDate: now,
            modifiedDate: now,
            fileSize: Int64(jpegData.count),
            width: width,
            height: height,
            isPrimary: true,
            photoDate: now
        )
        imageAssets[id] = asset
        imageJPEGData[id] = jpegData
        if inspiration {
            treeProjects[index].inspirationImageIDs.removeAll { $0 == id }
            treeProjects[index].inspirationImageIDs.insert(id, at: 0)
        } else if !treeProjects[index].imageIDs.contains(id) {
            treeProjects[index].imageIDs.append(id)
        }
        treeProjects[index].modifiedDate = now
        persistPhoto(asset, jpegData: jpegData)
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
        return asset
    }

    func removePhoto(fromTreeProject projectID: UUID, imageID: UUID) {
        guard let index = treeProjects.firstIndex(where: { $0.id == projectID }) else { return }
        let hadInspiration = treeProjects[index].inspirationImageIDs.contains(imageID)
        let hadProject = treeProjects[index].imageIDs.contains(imageID)
        guard hadInspiration || hadProject else { return }
        treeProjects[index].inspirationImageIDs.removeAll { $0 == imageID }
        treeProjects[index].imageIDs.removeAll { $0 == imageID }
        treeProjects[index].modifiedDate = .now
        discardImageAsset(id: imageID)
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
    }

    /// Optional Add to Tasks (CH3/CI1) — grower supplies Work Type.
    @discardableResult
    func addTaskFromTreeProjectStep(
        projectID: UUID,
        stepID: UUID,
        workTypeID: UUID
    ) -> CareTask? {
        guard let projectIndex = treeProjects.firstIndex(where: { $0.id == projectID }) else { return nil }
        guard let stepIndex = treeProjects[projectIndex].planSteps.firstIndex(where: { $0.id == stepID }) else {
            return nil
        }
        let project = treeProjects[projectIndex]
        var step = project.planSteps[stepIndex]
        guard step.taskID == nil else { return careTasks.first { $0.id == step.taskID } }
        let treeIDs = project.treeIDs.filter { tree(id: $0) != nil }
        guard !treeIDs.isEmpty else { return nil }
        let due = step.timelineDate ?? step.dueDate ?? Date.now
        let stepTitle = step.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let stepNotes = step.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        var notes = "From project \(project.displayTitle)"
        if !stepNotes.isEmpty { notes += "\n\n\(stepNotes)" }
        let task = CareTask(
            title: stepTitle.isEmpty ? "Project step" : stepTitle,
            workTypeID: workTypeID,
            treeIDs: treeIDs,
            dueDate: due,
            notes: notes
        )
        careTasks.append(task)
        step.taskID = task.id
        if step.dueDate == nil { step.dueDate = due }
        treeProjects[projectIndex].planSteps[stepIndex] = step
        treeProjects[projectIndex].modifiedDate = .now
        persistAll()
        enqueueTreeProjectCloudKitIfNeeded(id: projectID)
        enqueueCareTaskCloudKitIfNeeded(id: task.id)
        refreshTodayTasksNotification()
        return careTasks.first { $0.id == task.id }
    }

    private func allocateTreeProjectCode(for project: TreeProject) -> String? {
        let genusID = project.genusID ?? project.treeIDs.compactMap { tree(id: $0)?.genusID }.first
        let speciesID = project.speciesID ?? project.treeIDs.compactMap { tree(id: $0)?.speciesID }.first
        let cultivarID = project.cultivarID ?? project.treeIDs.compactMap { tree(id: $0)?.cultivarID }.first
        guard let genusID, let speciesID else { return nil }
        let genusName = GenusPreviewData.all.first { $0.id == genusID }?.name ?? ""
        let speciesName = SpeciesPreviewData.all.first { $0.id == speciesID }?.name ?? ""
        guard !genusName.isEmpty, !speciesName.isEmpty else { return nil }
        let cultivarName = cultivarID.flatMap { id in
            CultivarPreviewData.all.first { $0.id == id }?.name
        }
        let code = ProjectCodeService.nextCode(
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: cultivarName,
            existing: treeProjects
        )
        return code.isEmpty ? nil : code
    }

    // MARK: - Nursery Propagation (Cuttings / Air Layers)

    func nurseryPropagationProjects(kind: NurseryPropagationKind) -> [NurseryPropagationProject] {
        nurseryPropagationProjects
            .filter { $0.kind == kind }
            .sorted {
                if $0.updatedAt != $1.updatedAt { return $0.updatedAt > $1.updatedAt }
                return $0.projectCode.localizedStandardCompare($1.projectCode) == .orderedAscending
            }
    }

    func nurseryPropagationProject(id: UUID) -> NurseryPropagationProject? {
        nurseryPropagationProjects.first { $0.id == id }
    }

    @discardableResult
    func addNurseryPropagationProject(
        kind: NurseryPropagationKind,
        botanicalName: String,
        commonName: String = "",
        parentTreeID: UUID? = nil,
        quantity: Int = 1,
        locationID: UUID? = nil,
        notes: String = "",
        cuttingTakenAt: Date? = nil,
        cuttingWoodMaturity: NurseryCuttingWoodMaturity? = nil,
        cuttingBaseTechnique: NurseryCuttingBaseTechnique? = nil,
        cuttingStructure: NurseryCuttingStructure? = nil,
        airLayerStartedAt: Date? = nil,
        airLayerMethod: NurseryAirLayerMethod? = nil
    ) -> NurseryPropagationProject? {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        let botanical = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !botanical.isEmpty else { return nil }
        if kind == .airLayer, parentTreeID == nil { return nil }
        let qty = max(1, quantity)
        let code = nextNurseryPropagationCode(kind: kind)
        let now = Date.now
        var project = NurseryPropagationProject(
            kind: kind,
            projectCode: code,
            botanicalName: botanical,
            commonName: commonName.trimmingCharacters(in: .whitespacesAndNewlines),
            parentTreeID: parentTreeID,
            quantity: qty,
            stage: .planned,
            locationID: locationID,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            events: [
                NurseryPropagationEvent(
                    kind: .created,
                    quantity: qty,
                    notes: "\(kind.projectNoun) \(code) created."
                )
            ],
            cuttingTakenAt: kind == .cutting ? (cuttingTakenAt ?? now) : nil,
            cuttingWoodMaturity: kind == .cutting ? cuttingWoodMaturity : nil,
            cuttingBaseTechnique: kind == .cutting ? cuttingBaseTechnique : nil,
            cuttingStructure: kind == .cutting ? cuttingStructure : nil,
            airLayerMethod: kind == .airLayer ? (airLayerMethod ?? .completeRing) : nil,
            airLayerRootingAid: kind == .airLayer ? .none : nil,
            airLayerMediumPreset: kind == .airLayer ? .longFiberSphagnum : nil,
            airLayerRootDevelopment: kind == .airLayer ? .noRoots : nil,
            airLayerStartedAt: kind == .airLayer ? (airLayerStartedAt ?? now) : nil,
            createdAt: now,
            updatedAt: now
        )
        if let parentTreeID, let tree = tree(id: parentTreeID) {
            project.genusID = tree.genusID
            project.speciesID = tree.speciesID
            project.cultivarID = tree.cultivarID
            if project.botanicalName.isEmpty {
                project.botanicalName = tree.botanicalName
            }
            if project.commonName.isEmpty {
                project.commonName = tree.bonsaiName
            }
        }
        nurseryPropagationProjects.append(project)
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
        return nurseryPropagationProjects.first { $0.id == project.id }
    }

    func updateNurseryPropagationProject(
        id: UUID,
        botanicalName: String,
        commonName: String,
        parentTreeID: UUID?,
        quantity: Int,
        locationID: UUID?,
        notes: String,
        stage: NurseryPropagationStage,
        airLayerSeparated: Bool? = nil,
        airLayerSeparationDate: Date? = nil,
        airLayerSeparationNotes: String? = nil
    ) {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        guard let index = nurseryPropagationProjects.firstIndex(where: { $0.id == id }) else { return }
        let botanical = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !botanical.isEmpty else { return }
        let qty = max(1, quantity)
        let previousQuantity = nurseryPropagationProjects[index].quantity
        let previousStage = nurseryPropagationProjects[index].stage
        nurseryPropagationProjects[index].botanicalName = botanical
        nurseryPropagationProjects[index].commonName = commonName.trimmingCharacters(in: .whitespacesAndNewlines)
        nurseryPropagationProjects[index].parentTreeID = parentTreeID
        nurseryPropagationProjects[index].quantity = qty
        nurseryPropagationProjects[index].locationID = locationID
        nurseryPropagationProjects[index].notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let airLayerSeparated {
            nurseryPropagationProjects[index].airLayerSeparated = airLayerSeparated
            if airLayerSeparated, nurseryPropagationProjects[index].airLayerSeparationDate == nil {
                nurseryPropagationProjects[index].airLayerSeparationDate = airLayerSeparationDate ?? .now
            }
            if !airLayerSeparated {
                nurseryPropagationProjects[index].airLayerSeparationDate = nil
            } else if let airLayerSeparationDate {
                nurseryPropagationProjects[index].airLayerSeparationDate = airLayerSeparationDate
            }
        } else if let airLayerSeparationDate {
            nurseryPropagationProjects[index].airLayerSeparationDate = airLayerSeparationDate
        }
        if let airLayerSeparationNotes {
            nurseryPropagationProjects[index].airLayerSeparationNotes =
                airLayerSeparationNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if stage != previousStage {
            nurseryPropagationProjects[index].stage = stage
            if stage == .separated {
                nurseryPropagationProjects[index].airLayerSeparated = true
                if nurseryPropagationProjects[index].airLayerSeparationDate == nil {
                    nurseryPropagationProjects[index].airLayerSeparationDate = .now
                }
            }
            nurseryPropagationProjects[index].events.append(
                NurseryPropagationEvent(
                    kind: .stageChanged,
                    notes: "Stage set to \(stage.title(for: nurseryPropagationProjects[index].kind))."
                )
            )
        }
        if qty != previousQuantity {
            nurseryPropagationProjects[index].events.append(
                NurseryPropagationEvent(
                    kind: .quantityUpdated,
                    quantity: qty,
                    notes: "Quantity changed from \(previousQuantity) to \(qty)."
                )
            )
        }
        nurseryPropagationProjects[index].updatedAt = .now
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
    }

    /// Adds a JPEG original to a Cutting, Air Layer, or Graft. Newest photo shows in the box and the list.
    @discardableResult
    func addPhoto(
        toNurseryProject projectID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = nurseryPropagationProjects.firstIndex(where: { $0.id == projectID }) else { return nil }
        guard !jpegData.isEmpty else { return nil }

        let id = UUID()
        let now = Date.now
        let asset = ImageAsset(
            id: id,
            fileName: fileName,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"),
            createdDate: now,
            modifiedDate: now,
            fileSize: Int64(jpegData.count),
            width: width,
            height: height,
            isPrimary: true,
            photoDate: now
        )
        imageAssets[id] = asset
        imageJPEGData[id] = jpegData
        if !nurseryPropagationProjects[index].imageIDs.contains(id) {
            nurseryPropagationProjects[index].imageIDs.append(id)
        }
        nurseryPropagationProjects[index].updatedAt = now
        persistPhoto(asset, jpegData: jpegData)
        enqueueNurseryProjectCloudKitIfNeeded(id: projectID)
        return asset
    }

    func removePhoto(fromNurseryProject projectID: UUID, imageID: UUID) {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        guard let index = nurseryPropagationProjects.firstIndex(where: { $0.id == projectID }) else { return }
        guard nurseryPropagationProjects[index].imageIDs.contains(imageID) else { return }
        nurseryPropagationProjects[index].imageIDs.removeAll { $0 == imageID }
        nurseryPropagationProjects[index].updatedAt = .now
        discardImageAsset(id: imageID)
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
    }

    /// Creates trees from a nursery project (Mac Transfer to Tree).
    @discardableResult
    func createTreesFromNurseryPropagation(
        projectID: UUID,
        count: Int,
        locationID: UUID
    ) -> [Tree] {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        guard let index = nurseryPropagationProjects.firstIndex(where: { $0.id == projectID }) else {
            return []
        }
        var project = nurseryPropagationProjects[index]
        guard project.stage.canCreateTree else { return [] }
        let resolvedCount = max(1, count)
        let remaining = max(project.quantity - project.createdTreeIDs.count, 0)
        let createCount = min(resolvedCount, max(remaining, 1))
        let methodID = referenceCatalog.acquisitionMethods.first {
            $0.name == project.kind.acquisitionMethodName && $0.isActive
        }?.id
        var created: [Tree] = []
        for sequenceOffset in 1...createCount {
            let sequence = project.createdTreeIDs.count + sequenceOffset
            let parent = project.parentTreeID.flatMap { tree(id: $0) }
            let bonsaiName = "\(project.projectCode)-\(String(format: "%03d", sequence))"
            guard let newTree = createTree(
                botanicalName: project.botanicalName,
                nickname: "\(project.botanicalName) \(project.kind.singularTitle.lowercased()) \(sequence)",
                bonsaiName: bonsaiName,
                locationID: locationID,
                genusID: project.genusID ?? parent?.genusID,
                speciesID: project.speciesID ?? parent?.speciesID,
                cultivarID: project.cultivarID ?? parent?.cultivarID,
                propagation: project.kind.treePropagation,
                acquisitionDate: .now,
                acquisitionMethodID: methodID,
                acquisitionSourceName: project.projectCode,
                acquisitionNotes: "From \(project.kind.projectNoun.lowercased()) \(project.projectCode)."
            ) else { continue }
            created.append(newTree)
            project.createdTreeIDs.append(newTree.id)
            project.events.append(
                NurseryPropagationEvent(kind: .treeCreated, quantity: 1, notes: newTree.bonsaiName)
            )
        }
        if project.createdTreeIDs.count >= project.quantity {
            project.stage = .completed
            project.events.append(
                NurseryPropagationEvent(
                    kind: .stageChanged,
                    notes: "Completed — transferred to Trees."
                )
            )
        }
        project.updatedAt = .now
        nurseryPropagationProjects[index] = project
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
        return created
    }

    @discardableResult
    func advanceNurseryPropagationStage(id: UUID) -> NurseryPropagationStage? {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        guard let index = nurseryPropagationProjects.firstIndex(where: { $0.id == id }) else { return nil }
        let kind = nurseryPropagationProjects[index].kind
        var stage = nurseryPropagationProjects[index].stage
        if kind == .cutting, stage == .developing {
            stage = .potted
        } else if kind == .airLayer, stage == .developing {
            stage = .potted
        } else {
            let path = kind.mainPath
            guard let pathIndex = path.firstIndex(of: stage), pathIndex + 1 < path.count else { return nil }
            stage = path[pathIndex + 1]
        }
        nurseryPropagationProjects[index].stage = stage
        if stage == .separated {
            nurseryPropagationProjects[index].airLayerSeparated = true
            if nurseryPropagationProjects[index].airLayerSeparationDate == nil {
                nurseryPropagationProjects[index].airLayerSeparationDate = .now
            }
        }
        nurseryPropagationProjects[index].events.append(
            NurseryPropagationEvent(
                kind: .stageChanged,
                notes: "Moved to \(stage.title(for: kind))."
            )
        )
        nurseryPropagationProjects[index].updatedAt = .now
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
        return stage
    }

    @discardableResult
    func markNurseryPropagationFailed(id: UUID, notes: String = "") -> Bool {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        guard let index = nurseryPropagationProjects.firstIndex(where: { $0.id == id }) else { return false }
        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        nurseryPropagationProjects[index].stage = .failed
        nurseryPropagationProjects[index].events.append(
            NurseryPropagationEvent(
                kind: .failed,
                notes: trimmed.isEmpty ? "Marked failed by grower" : trimmed
            )
        )
        nurseryPropagationProjects[index].updatedAt = .now
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
        return true
    }

    func deleteNurseryPropagationProject(id: UUID) {
        let beforeNurseryProjectsForCloudKit = nurseryPropagationProjects
        nurseryPropagationProjects.removeAll { $0.id == id }
        let tasksBefore = careTasks
        careTasks = careTasks.compactMap { task in
            var next = task
            next.nurseryPropagationProjectIDs.removeAll { $0 == id }
            let hasOtherTargets = !next.treeIDs.isEmpty
                || !next.yamadoriIDs.isEmpty
                || !next.seedBatchIDs.isEmpty
                || !next.nurseryPropagationProjectIDs.isEmpty
                || next.libraryInventoryKind != nil
            return hasOtherTargets ? next : nil
        }
        persistAll()
        enqueueNurseryProjectChangesCloudKitIfNeeded(since: beforeNurseryProjectsForCloudKit)
        enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
    }

    private func nextNurseryPropagationCode(kind: NurseryPropagationKind) -> String {
        let year = Calendar.current.component(.year, from: Date())
        let prefix = "\(kind.codePrefix)-\(year)-"
        let existing = nurseryPropagationProjects(kind: kind)
            .map(\.projectCode)
            .compactMap { code -> Int? in
                guard code.hasPrefix(prefix) else { return nil }
                return Int(code.dropFirst(prefix.count))
            }
        let next = (existing.max() ?? 0) + 1
        return "\(prefix)\(String(format: "%02d", next))"
    }

    // MARK: - Reference Data (Settings)

    func referenceRecords(in category: ReferenceDataCategory) -> [ReferenceDataRecord] {
        referenceCatalog.records(in: category)
    }

    @discardableResult
    func saveReferenceDraft(_ draft: ReferenceDataDraft, in category: ReferenceDataCategory) -> Bool {
        guard referenceCatalog.save(draft, in: category) else { return false }
        persistReferenceCatalog()
        return true
    }

    func setReferenceActive(id: UUID, in category: ReferenceDataCategory, isActive: Bool) {
        referenceCatalog.setActive(id, in: category, isActive: isActive)
        persistReferenceCatalog()
    }

    func deleteReferenceItem(id: UUID, in category: ReferenceDataCategory) {
        referenceCatalog.delete(id, in: category)
        persistReferenceCatalog()
    }

    func nextReferenceSortOrder(in category: ReferenceDataCategory) -> Int {
        (referenceCatalog.records(in: category).map(\.sortOrder).max() ?? -1) + 1
    }

    /// Active styles for pickers (Settings catalog, not PreviewData). A→Å by name.
    var orderedStyles: [Style] {
        referenceCatalog.styles.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    /// Size Class stays in cm-interval order (seed sortOrder), not A→Å.
    var orderedSizeClasses: [SizeClass] {
        referenceCatalog.sizeClasses.filter(\.isActive).sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var orderedTreeStages: [TreeStage] {
        referenceCatalog.treeStages.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var orderedLightConditions: [LightCondition] {
        referenceCatalog.lightConditions.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var orderedPotTypes: [PotType] {
        referenceCatalog.potTypes.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var orderedAcquisitionMethods: [AcquisitionMethod] {
        referenceCatalog.acquisitionMethods.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var orderedWorkTypes: [WorkType] {
        referenceCatalog.workTypes.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var orderedFertilizerTypes: [FertilizerType] {
        referenceCatalog.fertilizerTypes.filter(\.isActive).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    /// Active soil components for the mix picker, same order as Mac (A→Å).
    var orderedSoilComponents: [SoilComponent] {
        referenceCatalog.soilComponents
            .filter(\.isActive)
            .sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    private func persistReferenceCatalog() {
        guard let store else { return }
        do {
            try store.saveReferenceCatalog(referenceCatalog)
            lastSaveError = nil
            noteLocalWrite()
        } catch {
            lastSaveError = "Bonsai World could not save Reference Data: \(error.localizedDescription)"
            print(lastSaveError ?? "")
        }
    }

    /// Seeds Tool Groups / Types / Brands when an older Reference Data file has none.
    private func ensureToolReferenceCatalogSeeded(store: MobileLibraryStore) {
        guard referenceCatalog.toolGroups.isEmpty,
              referenceCatalog.tools.isEmpty,
              referenceCatalog.toolBrands.isEmpty else { return }
        let seed = MobileReferenceCatalog.seededFromPreview()
        referenceCatalog.toolGroups = seed.toolGroups
        referenceCatalog.tools = seed.tools
        referenceCatalog.toolBrands = seed.toolBrands
        guard !store.isICloudDrive else { return }
        do {
            try store.saveReferenceCatalog(referenceCatalog)
            noteLocalWrite()
        } catch {
            lastSaveError = "Bonsai World could not save Reference Data: \(error.localizedDescription)"
            print(lastSaveError ?? "")
        }
    }

    /// One-time upgrade to development-only Tree Stages (Young Plant … Developed Bonsai).
    private func migrateTreeStagesVocabularyIfNeeded() {
        let key = "bonsai.world.migration.treeStage.v2"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        let merged = TreeStagePreviewData.mergeDevelopmentStages(
            existing: referenceCatalog.treeStages
        )
        referenceCatalog.treeStages = merged

        var remapped = 0
        for index in trees.indices {
            guard let originalID = trees[index].treeStageID else { continue }
            if let newID = TreeStagePreviewData.remappedStageID(from: originalID, stages: merged),
               newID != originalID {
                trees[index].treeStageID = newID
                remapped += 1
            }
        }

        persistReferenceCatalog()
        if remapped > 0, let store {
            do {
                try saveTreesAllowingForeignLeaseRetry(store: store, replaceEntireCatalog: false)
                lastSaveError = nil
                noteLocalWrite()
            } catch {
                lastSaveError = "Bonsai World could not save Trees after Tree Stage migration: \(error.localizedDescription)"
                print(lastSaveError ?? "")
            }
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    // MARK: - Pot Brands & Makers

    var orderedPotBrands: [PotBrand] {
        potBrands.sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    var activePotBrands: [PotBrand] {
        orderedPotBrands.filter(\.isActive)
    }

    func potBrand(id: UUID) -> PotBrand? {
        potBrands.first { $0.id == id }
    }

    func potMaker(id: UUID) -> PotMaker? {
        potMakers.first { $0.id == id }
    }

    /// Makers offered when assigning to a Pot: makers of the selected Brand, plus independents (Mac).
    func potMakersSelectable(forBrandID brandID: UUID?) -> [PotMaker] {
        let active = potMakers.filter(\.isActive)
        let independents = active.filter { $0.brandID == nil }
        let branded: [PotMaker]
        if let brandID {
            branded = active.filter { $0.brandID == brandID }
        } else {
            branded = []
        }
        return (branded + independents).sorted {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    func potMakers(forBrandID brandID: UUID) -> [PotMaker] {
        potMakers
            .filter { $0.isActive && $0.brandID == brandID }
            .sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    func independentPotMakers() -> [PotMaker] {
        potMakers
            .filter { $0.brandID == nil }
            .sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    @discardableResult
    func addPotBrand(name: String, kind: PotBrandKind = .brand, country: String = "", originText: String = "", notes: String = "") -> PotBrand? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let now = Date.now
        let brand = PotBrand(
            name: trimmed,
            kind: kind,
            country: country.trimmingCharacters(in: .whitespacesAndNewlines),
            originText: originText.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sortOrder: (potBrands.map(\.sortOrder).max() ?? 0) + 1,
            createdDate: now,
            modifiedDate: now
        )
        potBrands.append(brand)
        persistPotBrands()
        return brand
    }

    func updatePotBrand(_ brand: PotBrand) {
        guard let index = potBrands.firstIndex(where: { $0.id == brand.id }) else { return }
        var next = brand
        next.modifiedDate = .now
        potBrands[index] = next
        persistPotBrands()
    }

    func deletePotBrand(id: UUID) {
        guard !pots.contains(where: { $0.brandID == id }) else { return }
        guard !potMakers.contains(where: { $0.brandID == id }) else { return }
        potBrands.removeAll { $0.id == id }
        persistPotBrands()
    }

    @discardableResult
    func addPotMaker(
        name: String,
        brandID: UUID? = nil,
        makerType: PotMakerType = .unknown,
        generation: String = "",
        notes: String = ""
    ) -> PotMaker? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let now = Date.now
        let maker = PotMaker(
            name: trimmed,
            brandID: brandID,
            makerType: makerType,
            generation: generation.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sortOrder: (potMakers.map(\.sortOrder).max() ?? 0) + 1,
            createdDate: now,
            modifiedDate: now
        )
        potMakers.append(maker)
        persistPotBrands()
        return maker
    }

    func updatePotMaker(_ maker: PotMaker) {
        guard let index = potMakers.firstIndex(where: { $0.id == maker.id }) else { return }
        var next = maker
        next.modifiedDate = .now
        potMakers[index] = next
        persistPotBrands()
    }

    func deletePotMaker(id: UUID) {
        guard !pots.contains(where: { $0.makerID == id }) else { return }
        potMakers.removeAll { $0.id == id }
        persistPotBrands()
    }

    private func persistPotBrands() {
        guard let store else { return }
        do {
            try store.savePotBrandsAndMakers(
                brands: potBrands,
                makers: potMakers,
                seedVersion: potBrandsSeedVersion ?? PotBrandPreviewData.seedVersion
            )
            lastSaveError = nil
            noteLocalWrite()
        } catch {
            reportSaveFailure(error)
        }
    }

    func updatePot(
        id: UUID,
        name: String,
        countryOrigin: String = "",
        material: String,
        color: String = "",
        shape: String,
        condition: String,
        frostResistance: PotFrostResistance = .unknown,
        notes: String,
        status: PotStatus
    ) {
        guard let index = pots.firstIndex(where: { $0.id == id }) else { return }
        pots[index].name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        pots[index].countryOrigin = countryOrigin.trimmingCharacters(in: .whitespacesAndNewlines)
        pots[index].material = material.trimmingCharacters(in: .whitespacesAndNewlines)
        pots[index].color = color.trimmingCharacters(in: .whitespacesAndNewlines)
        pots[index].shape = shape.trimmingCharacters(in: .whitespacesAndNewlines)
        pots[index].condition = condition.trimmingCharacters(in: .whitespacesAndNewlines)
        pots[index].frostResistance = frostResistance
        pots[index].notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        // Lifecycle transitions that unassign are handled by assign/unassign helpers.
        if pots[index].status == .reserved, status != .reserved {
            pots[index].reservedForTreeID = nil
            clearPlannedReferences(to: id)
        }
        let nextStatus = (status == .reserved && pots[index].status != .reserved) ? pots[index].status : status
        if nextStatus != .inUse || pots[index].linkedTreeID != nil {
            pots[index].status = nextStatus
        }
        pots[index].modifiedDate = .now
        persistAll()
        enqueuePotCloudKitIfNeeded(id: id)
    }

    /// Assigns an Available inventory pot to a tree (Mac Assign Inventory Pot).
    @discardableResult
    func assignPot(_ potID: UUID, toTreeID treeID: UUID) -> Bool {
        guard let potIndex = pots.firstIndex(where: { $0.id == potID }) else { return false }
        guard let treeIndex = trees.firstIndex(where: { $0.id == treeID }) else { return false }
        var pot = pots[potIndex]
        let reservedHere = pot.status == .reserved && pot.reservedForTreeID == treeID
        guard pot.status == .available || reservedHere || (pot.status == .inUse && pot.linkedTreeID == treeID) else {
            return false
        }

        if let previousTreeID = pot.linkedTreeID, previousTreeID != treeID,
           let previousIndex = trees.firstIndex(where: { $0.id == previousTreeID }) {
            trees[previousIndex].currentPotID = nil
            trees[previousIndex].modifiedDate = .now
            pot.history.append(
                PotHistoryEntry(
                    kind: .unlinkedFromTree,
                    note: MobileTreePresentation.title(for: trees[previousIndex]),
                    relatedTreeID: previousTreeID
                )
            )
            pot.linkedTreeID = nil
            pot.status = .available
        }

        if let currentPotID = trees[treeIndex].currentPotID, currentPotID != potID {
            _ = unassignCurrentPot(fromTreeID: treeID)
            guard let refreshed = pots.firstIndex(where: { $0.id == potID }) else { return false }
            pot = pots[refreshed]
        }

        guard let index = pots.firstIndex(where: { $0.id == potID }) else { return false }
        pots[index].status = .inUse
        pots[index].linkedTreeID = treeID
        pots[index].reservedForTreeID = nil
        pots[index].history.append(
            PotHistoryEntry(
                kind: .linkedToTree,
                note: MobileTreePresentation.title(for: trees[treeIndex]),
                relatedTreeID: treeID
            )
        )
        pots[index].modifiedDate = .now
        trees[treeIndex].currentPotID = potID
        trees[treeIndex].modifiedDate = .now
        persistAll()
        enqueuePotCloudKitIfNeeded(id: potID)
        return true
    }

    @discardableResult
    func unassignCurrentPot(fromTreeID treeID: UUID) -> Bool {
        guard let treeIndex = trees.firstIndex(where: { $0.id == treeID }) else { return false }
        var potIndex = pots.firstIndex(where: { $0.linkedTreeID == treeID })
        if potIndex == nil, let potID = trees[treeIndex].currentPotID {
            potIndex = pots.firstIndex(where: { $0.id == potID })
        }
        guard let potIndex else {
            trees[treeIndex].currentPotID = nil
            trees[treeIndex].modifiedDate = .now
            persistAll()
            return true
        }
        pots[potIndex].linkedTreeID = nil
        pots[potIndex].reservedForTreeID = nil
        if pots[potIndex].status == .inUse || pots[potIndex].status == .reserved {
            pots[potIndex].status = .available
        }
        pots[potIndex].history.append(
            PotHistoryEntry(kind: .unlinkedFromTree, relatedTreeID: treeID)
        )
        pots[potIndex].modifiedDate = .now
        trees[treeIndex].currentPotID = nil
        trees[treeIndex].modifiedDate = .now
        persistAll()
        enqueuePotCloudKitIfNeeded(id: pots[potIndex].id)
        return true
    }

    /// Holds an Available pot for a planned Repotting. It stays off the tree until that work is completed.
    @discardableResult
    func reservePot(_ potID: UUID, forTreeID treeID: UUID) -> Bool {
        guard tree(id: treeID) != nil else { return false }
        guard let index = pots.firstIndex(where: { $0.id == potID }) else { return false }
        if pots[index].status == .reserved, pots[index].reservedForTreeID == treeID {
            return true
        }
        if pots[index].status == .reserved {
            pots[index].status = .available
            pots[index].reservedForTreeID = nil
            pots[index].history.append(PotHistoryEntry(kind: .reservationReleased))
        }
        guard pots[index].status == .available else { return false }
        let treeName = tree(id: treeID).map { MobileTreePresentation.title(for: $0) } ?? ""
        pots[index].status = .reserved
        pots[index].reservedForTreeID = treeID
        pots[index].history.append(
            PotHistoryEntry(kind: .reservedForTree, note: treeName, relatedTreeID: treeID)
        )
        pots[index].modifiedDate = .now
        persistAll()
        enqueuePotCloudKitIfNeeded(id: potID)
        return true
    }

    @discardableResult
    func releaseReservation(potID: UUID) -> Bool {
        guard let index = pots.firstIndex(where: { $0.id == potID }) else { return false }
        guard pots[index].status == .reserved else { return true }
        let treeID = pots[index].reservedForTreeID
        pots[index].status = .available
        pots[index].reservedForTreeID = nil
        pots[index].history.append(PotHistoryEntry(kind: .reservationReleased, relatedTreeID: treeID))
        pots[index].modifiedDate = .now
        persistAll()
        enqueuePotCloudKitIfNeeded(id: potID)
        return true
    }

    func plannedPot(forTaskID taskID: UUID) -> Pot? {
        guard let task = task(id: taskID), task.treeIDs.count == 1, let treeID = task.treeIDs.first else { return nil }
        return reservedPot(task.plannedPotID, forTreeID: treeID)
    }

    func plannedPot(forScheduleID scheduleID: UUID, treeID: UUID) -> Pot? {
        guard let potID = schedule(id: scheduleID)?.plannedPotByTreeID[treeID] else { return nil }
        return reservedPot(potID, forTreeID: treeID)
    }

    func plannedPot(for item: MobileTaskItem) -> Pot? {
        switch item.source {
        case .task(let taskID):
            return plannedPot(forTaskID: taskID)
        case .schedule(let scheduleID):
            return plannedPot(forScheduleID: scheduleID, treeID: item.treeID)
        }
    }

    @discardableResult
    func setPlannedPot(_ potID: UUID?, taskID: UUID) -> Bool {
        guard let index = careTasks.firstIndex(where: { $0.id == taskID }) else { return false }
        guard careTasks[index].status == .pending, careTasks[index].treeIDs.count == 1,
              let treeID = careTasks[index].treeIDs.first
        else { return false }
        let previous = careTasks[index].plannedPotID
        if previous == potID { return true }
        let tasksBefore = careTasks
        if let potID {
            guard reservePot(potID, forTreeID: treeID) else { return false }
            detachPlannedPot(potID, exceptTaskID: taskID, exceptScheduleID: nil, exceptTreeID: nil)
        }
        guard let refreshed = careTasks.firstIndex(where: { $0.id == taskID }) else { return false }
        careTasks[refreshed].plannedPotID = potID
        careTasks[refreshed].modifiedDate = .now
        if let previous, previous != potID {
            _ = releaseReservation(potID: previous)
        }
        persistAll()
        enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
        return true
    }

    @discardableResult
    func setPlannedPot(_ potID: UUID?, scheduleID: UUID, treeID: UUID) -> Bool {
        guard careSchedules.contains(where: { $0.id == scheduleID }) else { return false }
        let previous = schedule(id: scheduleID)?.plannedPotByTreeID[treeID]
        if previous == potID { return true }
        let tasksBefore = careTasks
        if let potID {
            guard reservePot(potID, forTreeID: treeID) else { return false }
            detachPlannedPot(potID, exceptTaskID: nil, exceptScheduleID: scheduleID, exceptTreeID: treeID)
        }
        guard let index = careSchedules.firstIndex(where: { $0.id == scheduleID }) else { return false }
        if let potID {
            careSchedules[index].plannedPotByTreeID[treeID] = potID
        } else {
            careSchedules[index].plannedPotByTreeID.removeValue(forKey: treeID)
        }
        careSchedules[index].modifiedDate = .now
        if let previous, previous != potID {
            _ = releaseReservation(potID: previous)
        }
        persistAll()
        enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
        enqueueCareScheduleCloudKitIfNeeded(id: scheduleID)
        return true
    }

    private func reservedPot(_ potID: UUID?, forTreeID treeID: UUID) -> Pot? {
        guard let potID, let pot = pot(id: potID) else { return nil }
        guard pot.status == .reserved, pot.reservedForTreeID == treeID else { return nil }
        return pot
    }

    private func applyReservedPot(_ potID: UUID?, toTreeID treeID: UUID) {
        guard let potID, let pot = pot(id: potID) else { return }
        guard pot.status == .reserved, pot.reservedForTreeID == treeID else { return }
        _ = assignPot(potID, toTreeID: treeID)
    }

    private func detachPlannedPot(
        _ potID: UUID,
        exceptTaskID: UUID?,
        exceptScheduleID: UUID?,
        exceptTreeID: UUID?
    ) {
        for index in careTasks.indices where careTasks[index].plannedPotID == potID && careTasks[index].id != exceptTaskID {
            careTasks[index].plannedPotID = nil
            careTasks[index].modifiedDate = .now
        }
        for index in careSchedules.indices {
            var map = careSchedules[index].plannedPotByTreeID
            var changed = false
            for (treeID, plannedID) in map where plannedID == potID {
                if careSchedules[index].id == exceptScheduleID, treeID == exceptTreeID { continue }
                map.removeValue(forKey: treeID)
                changed = true
            }
            if changed {
                careSchedules[index].plannedPotByTreeID = map
                careSchedules[index].modifiedDate = .now
                enqueueCareScheduleCloudKitIfNeeded(id: careSchedules[index].id)
            }
        }
    }

    private func clearPlannedReferences(to potID: UUID) {
        detachPlannedPot(potID, exceptTaskID: nil, exceptScheduleID: nil, exceptTreeID: nil)
    }

    func deletePot(id: UUID) {
        clearPlannedReferences(to: id)
        guard let index = pots.firstIndex(where: { $0.id == id }) else { return }
        if let treeID = pots[index].linkedTreeID,
           let treeIndex = trees.firstIndex(where: { $0.id == treeID }),
           trees[treeIndex].currentPotID == id {
            trees[treeIndex].currentPotID = nil
            trees[treeIndex].modifiedDate = .now
        }
        pots.remove(at: index)
        persistAll()
        enqueuePotCloudKitIfNeeded(id: id, deleted: true)
    }

    /// Adds a JPEG original to a Seed Batch. New UUID.
    @discardableResult
    func addPhoto(
        toSeedBatch batchID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = seedBatches.firstIndex(where: { $0.id == batchID }) else { return nil }
        guard !jpegData.isEmpty else { return nil }

        let id = UUID()
        let now = Date.now
        let becomesPrimary = true
        let asset = ImageAsset(
            id: id,
            fileName: fileName,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"),
            createdDate: now,
            modifiedDate: now,
            fileSize: Int64(jpegData.count),
            width: width,
            height: height,
            isPrimary: becomesPrimary,
            photoDate: now
        )
        imageAssets[id] = asset
        imageJPEGData[id] = jpegData
        if !seedBatches[index].imageIDs.contains(id) {
            seedBatches[index].imageIDs.append(id)
        }
        seedBatches[index].primaryImageID = id
        seedBatches[index].events.append(SeedBatchEvent(date: now, kind: .photoAdded, imageID: id))
        seedBatches[index].updatedAt = now
        persistPhoto(asset, jpegData: jpegData)
        enqueueSeedBatchCloudKitIfNeeded(id: batchID)
        return asset
    }

    func setPrimaryImage(seedBatchID: UUID, imageID: UUID) {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == seedBatchID }) else { return }
        guard seedBatches[index].imageIDs.contains(imageID) else { return }
        seedBatches[index].primaryImageID = imageID
        seedBatches[index].updatedAt = .now
        for id in seedBatches[index].imageIDs {
            imageAssets[id]?.isPrimary = id == imageID
            imageAssets[id]?.modifiedDate = .now
        }
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
    }

    func removePhoto(fromSeedBatch batchID: UUID, imageID: UUID) {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == batchID }) else { return }
        guard seedBatches[index].imageIDs.contains(imageID) else { return }
        seedBatches[index].imageIDs.removeAll { $0 == imageID }
        if seedBatches[index].primaryImageID == imageID {
            seedBatches[index].primaryImageID = seedBatches[index].imageIDs.first
        }
        seedBatches[index].updatedAt = .now
        discardImageAsset(id: imageID)
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
    }

    func deleteSeedBatch(id: UUID) {
        let beforeSeedBatchesForCloudKit = seedBatches
        guard let index = seedBatches.firstIndex(where: { $0.id == id }) else { return }
        let imageIDs = seedBatches[index].imageIDs
        seedBatches.remove(at: index)
        for imageID in imageIDs {
            discardImageAsset(id: imageID)
        }
        persistAll()
        enqueueSeedBatchChangesCloudKitIfNeeded(since: beforeSeedBatchesForCloudKit)
    }

    private func rememberJPEG(_ id: UUID, data: Data) {
        imageJPEGData[id] = data
        jpegOrder.removeAll { $0 == id }
        jpegOrder.append(id)
        while jpegOrder.count > jpegCacheLimit {
            imageJPEGData.removeValue(forKey: jpegOrder.removeFirst())
        }
    }

    private func promoteDownloadedImages() {
        guard let store, !pendingImagePaths.isEmpty else { return }
        let batch = Array(pendingImagePaths)
        let root = store.rootURL
        let isICloud = store.isICloudDrive
        Task.detached(priority: .utility) { [weak self] in
            if isICloud {
                // A download request on a file in an unlisted folder is a no-op — list the folders first.
                let folders = Set(batch.map { ($0 as NSString).deletingLastPathComponent })
                for folder in folders {
                    _ = try? FileManager.default.contentsOfDirectory(
                        atPath: root.appendingPathComponent(folder, isDirectory: true).path
                    )
                }
            }
            var ready: [String] = []
            for path in batch {
                let url = root.appendingPathComponent(path, isDirectory: false)
                if Self.fileLooksMaterialized(url) {
                    ready.append(path)
                } else if isICloud {
                    CloudDownload.request(url)
                }
            }
            guard !ready.isEmpty else { return }
            await MainActor.run {
                guard let self else { return }
                self.pendingImagePaths.subtract(ready)
                // Do not clear the thumb cache — scrolling cells keep what they have.
                self.imageRevision += 1
            }
        }
    }

    /// Builds missing Thumbnails/Previews off the main actor (Mac package layout).
    private func startDerivativeBackfillIfNeeded() {
        guard !isDerivativeBackfillRunning, let store else { return }
        let assets = Array(imageAssets.values)
        guard !assets.isEmpty else { return }
        isDerivativeBackfillRunning = true
        let root = store.rootURL
        derivativeBackfillTask = Task.detached(priority: .utility) { [weak self] in
            defer {
                Task { @MainActor in self?.isDerivativeBackfillRunning = false }
            }
            var built = 0
            for asset in assets {
                if Task.isCancelled { return }
                let thumbRel = MobileImageDerivativeKind.thumbnail.relativePath(id: asset.id)
                let previewRel = MobileImageDerivativeKind.preview.relativePath(id: asset.id)
                let thumbURL = root.appendingPathComponent(thumbRel, isDirectory: false)
                let previewURL = root.appendingPathComponent(previewRel, isDirectory: false)
                let needsThumb = !Self.fileLooksMaterialized(thumbURL)
                let needsPreview = !Self.fileLooksMaterialized(previewURL)
                guard needsThumb || needsPreview else { continue }
                let originalURL = root.appendingPathComponent(asset.relativePath, isDirectory: false)
                guard Self.fileLooksMaterialized(originalURL),
                      let original = Self.readFileWithTimeout(originalURL, seconds: 1.5),
                      !original.isEmpty
                else { continue }
                try? FileManager.default.createDirectory(
                    at: thumbURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try? FileManager.default.createDirectory(
                    at: previewURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                if needsThumb,
                   let jpeg = MobileImageDerivativeEncoder.jpegData(from: original, kind: .thumbnail) {
                    try? jpeg.write(to: thumbURL, options: .atomic)
                    MobileLocalDerivativeStore.save(id: asset.id, kind: .thumbnail, data: jpeg)
                }
                if needsPreview,
                   let jpeg = MobileImageDerivativeEncoder.jpegData(from: original, kind: .preview) {
                    try? jpeg.write(to: previewURL, options: .atomic)
                    MobileLocalDerivativeStore.save(id: asset.id, kind: .preview, data: jpeg)
                }
                built += 1
                if built == 1 || built.isMultiple(of: 20) {
                    await MainActor.run {
                        // Empty cells retry; already-visible thumbs stay in cache.
                        self?.imageRevision += 1
                    }
                }
            }
            guard built > 0 else { return }
            await MainActor.run {
                self?.imageRevision += 1
            }
        }
    }

    /// Fast existence + non-dataless check without DispatchGroup on the caller.
    private static func fileLooksMaterialized(_ url: URL) -> Bool {
        var attributeList = attrlist()
        attributeList.bitmapcount = u_short(ATTR_BIT_MAP_COUNT)
        attributeList.commonattr = attrgroup_t(ATTR_CMN_FLAGS)
        var buffer = (length: UInt32(0), flags: UInt32(0))
        let read = url.withUnsafeFileSystemRepresentation { pathPtr -> Int32 in
            guard let pathPtr else { return -1 }
            return getattrlist(pathPtr, &attributeList, &buffer, MemoryLayout.size(ofValue: buffer), 0)
        }
        guard read == 0 else { return false }
        return buffer.flags & UInt32(SF_DATALESS) == 0
    }

    private static func readFileWithTimeout(_ url: URL, seconds: TimeInterval) -> Data? {
        final class Box: @unchecked Sendable { var data: Data? }
        let box = Box()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .utility).async {
            defer { group.leave() }
            guard let handle = try? FileHandle(forReadingFrom: url) else { return }
            defer { try? handle.close() }
            box.data = try? handle.readToEnd()
        }
        guard group.wait(timeout: .now() + seconds) == .success else { return nil }
        return box.data
    }

    private func discardImageAsset(id: UUID, enqueueCloudKit: Bool = true) {
        let relativePath = imageAssets[id]?.relativePath
        imageAssets.removeValue(forKey: id)
        imageJPEGData.removeValue(forKey: id)
        jpegOrder.removeAll { $0 == id }
        if let relativePath, let store {
            try? store.deleteImageData(relativePath: relativePath)
        }
        try? FileManager.default.removeItem(
            at: MobileLocalDerivativeStore.fileURL(id: id, kind: .thumbnail)
        )
        try? FileManager.default.removeItem(
            at: MobileLocalDerivativeStore.fileURL(id: id, kind: .preview)
        )
        if let store {
            try? store.deleteImageData(
                relativePath: MobileImageDerivativeKind.thumbnail.relativePath(id: id)
            )
            try? store.deleteImageData(
                relativePath: MobileImageDerivativeKind.preview.relativePath(id: id)
            )
        }
        if enqueueCloudKit, !isApplyingCloudKit {
            let deletedID = id
            Task { @MainActor [weak self] in
                self?.cloudSyncApplier?.noteLocalImageDeleted(id: deletedID)
            }
        }
    }

    /// Removes all photos from Trees, Seed Batches, and Finds. Keeps other library data.
    func clearAllPhotos() {
        let ids = Set(imageAssets.keys).union(imageJPEGData.keys)
        for index in trees.indices {
            trees[index].imageIDs = []
            trees[index].primaryImageID = nil
            trees[index].modifiedDate = .now
        }
        for index in seedBatches.indices {
            seedBatches[index].imageIDs = []
            seedBatches[index].primaryImageID = nil
            seedBatches[index].updatedAt = .now
        }
        var changedFindIDs: [UUID] = []
        for index in yamadoriFinds.indices
        where !yamadoriFinds[index].imageIDs.isEmpty || yamadoriFinds[index].primaryImageID != nil {
            yamadoriFinds[index].imageIDs = []
            yamadoriFinds[index].primaryImageID = nil
            yamadoriFinds[index].modifiedDate = .now
            changedFindIDs.append(yamadoriFinds[index].id)
        }
        for id in ids {
            discardImageAsset(id: id)
        }
        persistAll()
        for findID in changedFindIDs {
            enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        }
    }

    private func nextSeedBatchCode(botanicalName: String, year: Int) -> String {
        let parts = botanicalName.split(separator: " ")
        let prefix: String = {
            if parts.count >= 2 {
                return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
            }
            return String(botanicalName.prefix(2)).uppercased()
        }()
        let existing = seedBatches.filter { $0.seedYear == year && $0.batchCode.hasPrefix("\(prefix)-\(year)-") }
        let next = existing.count + 1
        return "\(prefix)-\(year)-\(String(format: "%02d", next))"
    }

    // MARK: - Soil

    var orderedSoilMixes: [SoilMix] {
        soilMixes
            .filter(\.isActive)
            .sorted {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    func soilMix(id: UUID) -> SoilMix? {
        soilMixes.first { $0.id == id }
    }

    @discardableResult
    func addSoilMix(name: String, notes: String = "", parts: [SoilMixPart] = []) -> SoilMix? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let nextOrder = (soilMixes.map(\.sortOrder).max() ?? 0) + 1
        let mix = SoilMix(
            name: trimmed,
            mixDescription: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            parts: parts,
            sortOrder: nextOrder,
            modifiedDate: .now
        )
        soilMixes.append(mix)
        persistAll()
        enqueueSoilMixCloudKitIfNeeded(id: mix.id)
        return soilMixes.first { $0.id == mix.id }
    }

    func updateSoilMix(id: UUID, name: String, notes: String, parts: [SoilMixPart]) {
        guard let index = soilMixes.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        soilMixes[index].name = trimmed
        soilMixes[index].mixDescription = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        soilMixes[index].parts = parts
        soilMixes[index].modifiedDate = .now
        persistAll()
        enqueueSoilMixCloudKitIfNeeded(id: id)
    }

    /// Deletes a Soil Mix and clears `soilMixID` on Trees that referenced it.
    func deleteSoilMix(id: UUID) {
        guard soilMixes.contains(where: { $0.id == id }) else { return }
        soilMixes.removeAll { $0.id == id }
        for index in trees.indices where trees[index].soilMixID == id {
            trees[index].soilMixID = nil
            trees[index].modifiedDate = .now
        }
        for index in seedBatches.indices where seedBatches[index].soilMixID == id {
            seedBatches[index].soilMixID = nil
            seedBatches[index].updatedAt = .now
        }
        persistAll()
        enqueueSoilMixCloudKitIfNeeded(id: id, deleted: true)
    }

    // MARK: - Soil Stock

    var orderedSoilStockItems: [SoilStockItem] {
        soilStockItems.sorted { a, b in
            let nameA = soilComponentName(for: a.componentID)
            let nameB = soilComponentName(for: b.componentID)
            if nameA != nameB {
                return nameA.localizedStandardCompare(nameB) == .orderedAscending
            }
            return a.brand.localizedStandardCompare(b.brand) == .orderedAscending
        }
    }

    func soilStockItem(id: UUID) -> SoilStockItem? {
        soilStockItems.first { $0.id == id }
    }

    func soilComponentName(for componentID: UUID) -> String {
        referenceCatalog.soilComponents.first { $0.id == componentID }?.name ?? "Unknown material"
    }

    @discardableResult
    func addSoilStockItem(_ item: SoilStockItem) throws -> SoilStockItem {
        guard item.bagSizeLiters > 0 else {
            throw MobileSoilStockError.bagSizeMustBePositive
        }
        guard item.bagCount >= 0 else {
            throw MobileSoilStockError.bagCountCannotBeNegative
        }
        var saved = item
        saved.brand = item.brand.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.supplier = item.supplier.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.batchReference = item.batchReference.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.notes = item.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.updatedAt = .now
        soilStockItems.append(saved)
        persistAll()
        enqueueSoilStockCloudKitIfNeeded(id: saved.id)
        return saved
    }

    func updateSoilStockItem(_ item: SoilStockItem) throws {
        guard let index = soilStockItems.firstIndex(where: { $0.id == item.id }) else {
            throw MobileSoilStockError.notFound
        }
        guard item.bagSizeLiters > 0 else {
            throw MobileSoilStockError.bagSizeMustBePositive
        }
        guard item.bagCount >= 0 else {
            throw MobileSoilStockError.bagCountCannotBeNegative
        }
        var saved = item
        saved.brand = item.brand.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.supplier = item.supplier.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.batchReference = item.batchReference.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.notes = item.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.updatedAt = .now
        soilStockItems[index] = saved
        persistAll()
        enqueueSoilStockCloudKitIfNeeded(id: saved.id)
    }

    func deleteSoilStockItem(id: UUID) {
        guard soilStockItems.contains(where: { $0.id == id }) else { return }
        soilStockItems.removeAll { $0.id == id }
        persistAll()
        enqueueSoilStockCloudKitIfNeeded(id: id, deleted: true)
    }

    // MARK: - Inventory

    var orderedInventoryStock: [InventoryStockItem] {
        inventoryStock.sorted {
            if $0.kind.title != $1.kind.title {
                return $0.kind.title.localizedStandardCompare($1.kind.title) == .orderedAscending
            }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }

    /// Low stock: quantity ≤ 0, or below `minimumQuantity` when that floor is set.
    func isInventoryLowStock(_ item: InventoryStockItem) -> Bool {
        item.quantity <= 0 || item.isLowStock
    }

    var lowInventoryStock: [InventoryStockItem] {
        orderedInventoryStock.filter(isInventoryLowStock)
    }

    func inventoryItem(id: UUID) -> InventoryStockItem? {
        inventoryStock.first { $0.id == id }
    }

    /// Field New Inventory — Name + Kind + Quantity + Minimum (+ Tool catalog fields).
    @discardableResult
    func addInventoryItem(
        name: String,
        kind: InventoryStockKind,
        quantity: Double,
        minimumQuantity: Double = 0,
        catalogItemID: UUID? = nil,
        brand: String = ""
    ) -> InventoryStockItem? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard quantity >= 0, minimumQuantity >= 0 else { return nil }
        let now = Date.now
        let item = InventoryStockItem(
            kind: kind,
            catalogItemID: catalogItemID,
            name: trimmed,
            brand: brand.trimmingCharacters(in: .whitespacesAndNewlines),
            quantity: quantity,
            minimumQuantity: minimumQuantity,
            createdAt: now,
            updatedAt: now
        )
        inventoryStock.append(item)
        persistAll()
        return inventoryStock.first { $0.id == item.id }
    }

    func updateInventoryItem(
        id: UUID,
        name: String,
        kind: InventoryStockKind,
        quantity: Double,
        minimumQuantity: Double,
        catalogItemID: UUID? = nil,
        brand: String? = nil
    ) {
        guard let index = inventoryStock.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard quantity >= 0, minimumQuantity >= 0 else { return }
        inventoryStock[index].name = trimmed
        inventoryStock[index].kind = kind
        inventoryStock[index].quantity = quantity
        inventoryStock[index].minimumQuantity = minimumQuantity
        if kind == .tool {
            inventoryStock[index].catalogItemID = catalogItemID
            if let brand {
                inventoryStock[index].brand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        inventoryStock[index].updatedAt = .now
        persistAll()
    }

    /// Adjusts quantity by `delta`, floored at 0.
    func adjustInventoryQuantity(id: UUID, by delta: Double) {
        guard let index = inventoryStock.firstIndex(where: { $0.id == id }) else { return }
        inventoryStock[index].quantity = max(0, inventoryStock[index].quantity + delta)
        inventoryStock[index].updatedAt = .now
        persistAll()
    }

    func deleteInventoryItem(id: UUID) {
        guard inventoryStock.contains(where: { $0.id == id }) else { return }
        inventoryStock.removeAll { $0.id == id }
        persistAll()
    }

    func economyEntries(kind: EconomyLedgerKind) -> [EconomyLedgerEntry] {
        economyLedgerEntries
            .filter { $0.kind == kind }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    @discardableResult
    func upsertEconomyLedgerEntry(_ entry: EconomyLedgerEntry) -> EconomyLedgerEntry? {
        let trimmed = entry.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var saved = entry
        saved.title = trimmed
        saved.notes = entry.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.updatedAt = .now
        if let index = economyLedgerEntries.firstIndex(where: { $0.id == entry.id }) {
            saved.createdAt = economyLedgerEntries[index].createdAt
            economyLedgerEntries[index] = saved
        } else {
            saved.createdAt = .now
            economyLedgerEntries.append(saved)
        }
        persistAll()
        return saved
    }

    func deleteEconomyLedgerEntry(id: UUID) {
        guard economyLedgerEntries.contains(where: { $0.id == id }) else { return }
        economyLedgerEntries.removeAll { $0.id == id }
        persistAll()
    }

    private static func completesInstantly(workTypeID: UUID) -> Bool {
        workTypeID == CanonicalWorkTypeID.watering
    }

    private static func expiresIfMissed(workTypeID: UUID) -> Bool {
        workTypeID == CanonicalWorkTypeID.watering
    }

    private static func isOverdue(_ dueDate: Date, now: Date, calendar: Calendar) -> Bool {
        calendar.startOfDay(for: dueDate) < calendar.startOfDay(for: now)
    }

    private static func belongs(
        dueDate: Date,
        expiresIfMissed: Bool,
        to horizon: MobileTasksHorizon,
        now: Date,
        calendar: Calendar
    ) -> Bool {
        let overdue = isOverdue(dueDate, now: now, calendar: calendar)
        if horizon == .overdue {
            return overdue && !expiresIfMissed
        }
        if overdue {
            return false
        }
        if horizon == .nextYear {
            return calendar.component(.year, from: dueDate) > calendar.component(.year, from: now)
        }
        switch horizon {
        case .today:
            return calendar.isDateInToday(dueDate)
        case .thisWeek:
            return calendar.isDate(dueDate, equalTo: now, toGranularity: .weekOfYear)
        case .thisMonth:
            return calendar.isDate(dueDate, equalTo: now, toGranularity: .month)
        case .thisYear:
            return calendar.isDate(dueDate, equalTo: now, toGranularity: .year)
        case .overdue, .nextYear:
            return false
        }
    }

    /// True when any remaining tree already has this Bonsai Name.
    func isBonsaiNameInUse(_ name: String) -> Bool {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return false }
        return trees.contains {
            $0.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(needle) == .orderedSame
        }
    }

    /// Next official sequence for a species. Same rule as Mac: lowest unused number on remaining trees.
    func nextBonsaiNameSequence(for speciesID: UUID) -> Int {
        TreeNamingService.nextSequence(forSpecies: speciesID, existingTrees: trees)
    }

    /// Field New Tree. Bonsai Name is the Mac format, or a confirmed override.
    @discardableResult
    func createTree(
        botanicalName: String,
        nickname: String,
        bonsaiName: String,
        locationID: UUID,
        genusID: UUID? = nil,
        speciesID: UUID? = nil,
        cultivarID: UUID? = nil,
        styleID: UUID? = nil,
        sizeClassID: UUID? = nil,
        treeStageID: UUID? = nil,
        soilMixID: UUID? = nil,
        potTypeID: UUID? = nil,
        potColor: String = "",
        lightConditionID: UUID? = nil,
        homeLocationID: UUID? = nil,
        winterLocationID: UUID? = nil,
        placementStrategy: TreePlacementStrategy = .seasonal,
        seasonPlacement: TreeSeasonPlacement = .summer,
        propagation: TreePropagation? = nil,
        acquisitionDate: Date? = nil,
        acquisitionMethodID: UUID? = nil,
        acquisitionSourceName: String = "",
        purchasePrice: Decimal? = nil,
        currentValue: Decimal? = nil,
        acquisitionNotes: String = "",
        lastRepottedDate: Date? = nil,
        repottingIntervalYears: Int? = nil,
        heightMillimetres: Int? = nil,
        crownWidthMillimetres: Int? = nil,
        nebariWidthMillimetres: Int? = nil,
        trunkDiameterMillimetres: Int? = nil
    ) -> Tree? {
        let botanical = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !botanical.isEmpty, !name.isEmpty else { return nil }
        guard genusID != nil, speciesID != nil else { return nil }
        guard !isBonsaiNameInUse(name) else { return nil }
        let homeID = homeLocationID ?? locationID
        guard location(id: homeID) != nil else { return nil }
        var tree = Tree(
            botanicalName: botanical,
            nickname: nickname.trimmingCharacters(in: .whitespacesAndNewlines),
            bonsaiName: name,
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: cultivarID,
            styleID: styleID,
            sizeClassID: sizeClassID,
            treeStageID: treeStageID,
            healthStatus: .stable,
            locationID: homeID,
            homeLocationID: homeID,
            winterLocationID: winterLocationID,
            soilMixID: soilMixID,
            potTypeID: potTypeID,
            potColor: potColor.trimmingCharacters(in: .whitespacesAndNewlines),
            lightConditionID: lightConditionID,
            heightMillimetres: heightMillimetres,
            crownWidthMillimetres: crownWidthMillimetres,
            nebariWidthMillimetres: nebariWidthMillimetres,
            trunkDiameterMillimetres: trunkDiameterMillimetres,
            propagation: propagation,
            acquisitionDate: acquisitionDate,
            acquisitionMethodID: acquisitionMethodID,
            acquisitionSourceName: acquisitionSourceName.trimmingCharacters(in: .whitespacesAndNewlines),
            purchasePrice: purchasePrice,
            currentValue: currentValue,
            acquisitionNotes: acquisitionNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            lastRepottedDate: lastRepottedDate,
            repottingIntervalYears: repottingIntervalYears,
            placementStrategy: placementStrategy,
            seasonPlacement: seasonPlacement
        )
        tree.syncStandingLocationFromPlacement()
        trees.append(tree)
        markTreeDirtyForCloudKit(tree.id)
        syncAutoRepottingSchedule(for: tree.id)
        persistAll()
        return trees.first { $0.id == tree.id }
    }

    /// Writes the first measurement session beside the tree, in Mac's history file.
    func appendInitialMeasurement(_ record: TreeMeasurementRecord) {
        try? store?.appendTreeMeasurement(record)
    }

    /// Appends a measurement session and updates denormalized Tree fields (Mac Enter measurements).
    func appendTreeMeasurement(
        treeID: UUID,
        measuredAt: Date,
        heightMillimetres: Int?,
        crownWidthMillimetres: Int?,
        nebariWidthMillimetres: Int?,
        trunkDiameterMillimetres: Int?
    ) {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return }
        let record = TreeMeasurementRecord(
            treeID: treeID,
            measuredAt: measuredAt,
            heightMillimetres: heightMillimetres,
            crownWidthMillimetres: crownWidthMillimetres,
            nebariWidthMillimetres: nebariWidthMillimetres,
            trunkDiameterMillimetres: trunkDiameterMillimetres
        )
        guard record.hasAnyValue else { return }
        if let heightMillimetres { trees[index].heightMillimetres = heightMillimetres }
        if let crownWidthMillimetres { trees[index].crownWidthMillimetres = crownWidthMillimetres }
        if let nebariWidthMillimetres { trees[index].nebariWidthMillimetres = nebariWidthMillimetres }
        if let trunkDiameterMillimetres { trees[index].trunkDiameterMillimetres = trunkDiameterMillimetres }
        trees[index].modifiedDate = .now
        markTreeDirtyForCloudKit(treeID)
        try? store?.appendTreeMeasurement(record)
        persistAll()
    }

    /// Permanently removes a Tree, its photos, work, and tasks. Clears Collection membership and Find links.
    func deleteTree(id: UUID) {
        guard let index = trees.firstIndex(where: { $0.id == id }) else { return }
        let imageIDs = trees[index].imageIDs
        let workBefore = workRecords
        let tasksBefore = careTasks
        let schedulesBefore = careSchedules
        trees.remove(at: index)
        pendingCloudKitTreeIDs.remove(id)
        if !isApplyingCloudKit {
            let deletedID = id
            Task { @MainActor [weak self] in
                self?.cloudSyncApplier?.noteLocalTreeDeleted(id: deletedID)
            }
        }

        workRecords = workRecords.compactMap { record in
            var next = record
            next.treeIDs.removeAll { $0 == id }
            return next.treeIDs.isEmpty ? nil : next
        }
        careTasks = careTasks.compactMap { task in
            var next = task
            next.treeIDs.removeAll { $0 == id }
            let hasOtherTargets = !next.treeIDs.isEmpty
                || !next.yamadoriIDs.isEmpty
                || !next.seedBatchIDs.isEmpty
                || !next.nurseryPropagationProjectIDs.isEmpty
                || next.libraryInventoryKind != nil
            return hasOtherTargets ? next : nil
        }
        // Drop tree from schedule targets; remove schedule if no trees remain.
        careSchedules = careSchedules.compactMap { schedule in
            guard case .trees(let ids) = schedule.target, ids.contains(id) else { return schedule }
            var nextIDs = ids
            nextIDs.remove(id)
            guard !nextIDs.isEmpty else { return nil }
            var next = schedule
            next.target = .trees(nextIDs)
            next.modifiedDate = .now
            return next
        }
        var changedCollectionIDs: [UUID] = []
        for collectionIndex in collections.indices where collections[collectionIndex].treeIDs.contains(id) {
            collections[collectionIndex].treeIDs.removeAll { $0 == id }
            // A CloudKit-applied delete cleans locally without restamping (originating record wins).
            if !isApplyingCloudKit {
                collections[collectionIndex].modifiedDate = .now
                changedCollectionIDs.append(collections[collectionIndex].id)
            }
        }
        var changedFindIDs: [UUID] = []
        for findIndex in yamadoriFinds.indices where yamadoriFinds[findIndex].linkedTreeID == id {
            yamadoriFinds[findIndex].linkedTreeID = nil
            // A CloudKit-applied delete cleans locally without restamping (originating record wins).
            if !isApplyingCloudKit {
                yamadoriFinds[findIndex].modifiedDate = .now
                changedFindIDs.append(yamadoriFinds[findIndex].id)
            }
        }
        for imageID in imageIDs {
            discardImageAsset(id: imageID)
        }
        nextTreesPersistReplacesCatalog = true
        persistAll()
        enqueueWorkChangesCloudKitIfNeeded(since: workBefore)
        enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
        enqueueCareScheduleChangesCloudKitIfNeeded(since: schedulesBefore)
        for collectionID in changedCollectionIDs {
            enqueueCollectionCloudKitIfNeeded(id: collectionID)
        }
        for findID in changedFindIDs {
            enqueueYamadoriFindCloudKitIfNeeded(id: findID)
        }
        refreshTodayTasksNotification()
    }

    /// Commits core editable fields; other overview fields stay as stored on the Tree.
    func updateTree(
        id: UUID,
        nickname: String,
        locationID: UUID,
        soilMixID: UUID?,
        notes: String,
        healthStatus: TreeHealthStatus,
        healthCause: String
    ) {
        guard let tree = tree(id: id) else { return }
        let membership = Set(
            collections
                .filter { $0.isManual && $0.treeIDs.contains(id) }
                .map(\.id)
        )
        updateTree(
            id: id,
            nickname: nickname,
            locationID: locationID,
            soilMixID: soilMixID,
            potTypeID: tree.potTypeID,
            lightConditionID: tree.lightConditionID,
            styleID: tree.styleID,
            sizeClassID: tree.sizeClassID,
            treeStageID: tree.treeStageID,
            propagation: tree.propagation,
            acquisitionDate: tree.acquisitionDate,
            acquisitionMethodID: tree.acquisitionMethodID,
            acquisitionSourceName: tree.acquisitionSourceName,
            purchasePrice: tree.purchasePrice,
            acquisitionNotes: tree.acquisitionNotes,
            lastRepottedDate: tree.lastRepottedDate,
            repottingIntervalYears: tree.repottingIntervalYears,
            notes: notes,
            healthStatus: healthStatus,
            healthCause: healthCause,
            manualCollectionIDs: membership
        )
    }

    /// Commits Overview editable fields (Mac Tree Detail Overview). Identity and photos unchanged.
    func updateTree(
        id: UUID,
        nickname: String,
        locationID: UUID,
        homeLocationID: UUID? = nil,
        winterLocationID: UUID? = nil,
        placementStrategy: TreePlacementStrategy? = nil,
        seasonPlacement: TreeSeasonPlacement? = nil,
        soilMixID: UUID?,
        potTypeID: UUID?,
        potColor: String = "",
        lightConditionID: UUID?,
        styleID: UUID?,
        sizeClassID: UUID?,
        treeStageID: UUID?,
        propagation: TreePropagation?,
        acquisitionDate: Date?,
        acquisitionMethodID: UUID?,
        acquisitionSourceName: String,
        purchasePrice: Decimal?,
        currentValue: Decimal? = nil,
        acquisitionNotes: String,
        lastRepottedDate: Date?,
        repottingIntervalYears: Int?,
        notes: String,
        healthStatus: TreeHealthStatus,
        healthCause: String,
        manualCollectionIDs: Set<UUID>
    ) {
        guard let index = trees.firstIndex(where: { $0.id == id }) else { return }
        trees[index].nickname = nickname
        trees[index].homeLocationID = homeLocationID ?? locationID
        trees[index].winterLocationID = winterLocationID
        if let placementStrategy {
            trees[index].placementStrategy = placementStrategy
        }
        if let seasonPlacement {
            trees[index].seasonPlacement = seasonPlacement
        }
        trees[index].syncStandingLocationFromPlacement()
        trees[index].soilMixID = soilMixID
        trees[index].potTypeID = potTypeID
        trees[index].potColor = potColor.trimmingCharacters(in: .whitespacesAndNewlines)
        trees[index].lightConditionID = lightConditionID
        trees[index].styleID = styleID
        trees[index].sizeClassID = sizeClassID
        trees[index].treeStageID = treeStageID
        trees[index].propagation = propagation
        trees[index].acquisitionDate = acquisitionDate
        trees[index].acquisitionMethodID = acquisitionMethodID
        trees[index].acquisitionSourceName = acquisitionSourceName.trimmingCharacters(in: .whitespacesAndNewlines)
        trees[index].purchasePrice = purchasePrice
        trees[index].currentValue = currentValue
        trees[index].acquisitionNotes = acquisitionNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        trees[index].lastRepottedDate = lastRepottedDate
        trees[index].repottingIntervalYears = repottingIntervalYears.map { max(1, min(20, $0)) }
        trees[index].notes = notes
        trees[index].healthStatus = healthStatus
        trees[index].healthCause = healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        trees[index].modifiedDate = .now
        markTreeDirtyForCloudKit(id)

        var changedCollectionIDs: [UUID] = []
        for collectionIndex in collections.indices where collections[collectionIndex].isManual {
            let collectionID = collections[collectionIndex].id
            let shouldBelong = manualCollectionIDs.contains(collectionID)
            let currentlyBelongs = collections[collectionIndex].treeIDs.contains(id)
            if shouldBelong, !currentlyBelongs {
                collections[collectionIndex].treeIDs.append(id)
            } else if !shouldBelong, currentlyBelongs {
                collections[collectionIndex].treeIDs.removeAll { $0 == id }
            } else {
                continue
            }
            collections[collectionIndex].modifiedDate = .now
            changedCollectionIDs.append(collectionID)
        }

        syncAutoRepottingSchedule(for: id)
        persistAll()
        for collectionID in changedCollectionIDs {
            enqueueCollectionCloudKitIfNeeded(id: collectionID)
        }
    }

    /// Updates the full Shaping workbook for a tree (Mac Tree Detail → Shaping).
    func updateShaping(treeID: UUID, shaping: TreeShaping) {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return }
        trees[index].shaping = shaping
        trees[index].modifiedDate = .now
        markTreeDirtyForCloudKit(treeID)
        persistAll()
    }

    /// Updates one Shaping area record.
    func updateShapingArea(treeID: UUID, area: ShapingAreaID, record: ShapingAreaRecord) {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return }
        var shaping = trees[index].shaping ?? .empty
        if !shaping.didMigrateVision {
            if let vision = trees[index].vision {
                shaping.migrateFromVision(vision)
            }
            shaping.didMigrateVision = true
        }
        shaping.setRecord(record, for: area)
        trees[index].shaping = shaping
        trees[index].modifiedDate = .now
        persistAll()
    }

    /// Ensures Vision→Shaping migration once, then returns current shaping.
    func shaping(for treeID: UUID) -> TreeShaping {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return .empty }
        var shaping = trees[index].shaping ?? .empty
        guard !shaping.didMigrateVision else { return shaping }
        if let vision = trees[index].vision {
            shaping.migrateFromVision(vision)
        }
        shaping.didMigrateVision = true
        trees[index].shaping = shaping
        trees[index].modifiedDate = .now
        persistAll()
        return shaping
    }

    // MARK: - Auto Repotting Schedule (Mac RepottingCareService)

    private static let autoRepottingTitle = "Repotting"
    private static let autoRepottingSeasonNote =
        "Repotting season is March–May. Next due is placed in that window."

    /// Create / update / remove the auto Schedule for one tree (Mac `syncSchedule(for:)`).
    func syncAutoRepottingSchedule(for treeID: UUID) {
        let schedulesBefore = careSchedules
        defer { enqueueCareScheduleChangesCloudKitIfNeeded(since: schedulesBefore) }
        guard CareAutomationStore.isOn("repotting") else {
            removeAutoRepottingSchedule(for: treeID)
            return
        }
        guard let tree = tree(id: treeID), tree.isInCare else {
            removeAutoRepottingSchedule(for: treeID)
            return
        }
        guard let interval = tree.repottingIntervalYears, interval >= 1,
              let lastRepotted = tree.lastRepottedDate
        else {
            removeAutoRepottingSchedule(for: treeID)
            return
        }

        let workTypeID = CanonicalWorkTypeID.repotting
        ensureBaselineRepottingWork(treeID: treeID, lastRepotted: lastRepotted, workTypeID: workTypeID)

        let recurrence = CareRecurrenceRule(unit: .year, interval: interval)
        if var existing = autoRepottingSchedule(for: treeID) {
            var changed = false
            if existing.recurrence.interval != interval || existing.recurrence.unit != .year {
                existing.recurrence = recurrence
                changed = true
            }
            if existing.workTypeID != workTypeID {
                existing.workTypeID = workTypeID
                changed = true
            }
            if existing.title != Self.autoRepottingTitle {
                existing.title = Self.autoRepottingTitle
                changed = true
            }
            if existing.notes != Self.autoRepottingSeasonNote {
                existing.notes = Self.autoRepottingSeasonNote
                changed = true
            }
            if !existing.isActive {
                existing.isActive = true
                changed = true
            }
            if existing.systemKind != .autoRepotting {
                existing.systemKind = .autoRepotting
                changed = true
            }
            if changed {
                existing.modifiedDate = .now
                if let index = careSchedules.firstIndex(where: { $0.id == existing.id }) {
                    careSchedules[index] = existing
                }
            }
            return
        }

        careSchedules.append(
            CareSchedule(
                title: Self.autoRepottingTitle,
                workTypeID: workTypeID,
                target: .trees(Set([treeID])),
                recurrence: recurrence,
                systemKind: .autoRepotting,
                notes: Self.autoRepottingSeasonNote
            )
        )
    }

    private func autoRepottingSchedule(for treeID: UUID) -> CareSchedule? {
        careSchedules.first { schedule in
            guard schedule.systemKind == .autoRepotting else { return false }
            if case .trees(let ids) = schedule.target {
                return ids.contains(treeID)
            }
            return false
        }
    }

    private func removeAutoRepottingSchedule(for treeID: UUID) {
        let removing = careSchedules.filter { schedule in
            guard schedule.systemKind == .autoRepotting else { return false }
            if case .trees(let ids) = schedule.target {
                return ids.contains(treeID)
            }
            return false
        }
        for schedule in removing {
            for potID in schedule.plannedPotByTreeID.values {
                _ = releaseReservation(potID: potID)
            }
        }
        careSchedules.removeAll { schedule in
            guard schedule.systemKind == .autoRepotting else { return false }
            if case .trees(let ids) = schedule.target {
                return ids.contains(treeID)
            }
            return false
        }
        if !removing.isEmpty {
            persistAll()
        }
    }

    private func ensureBaselineRepottingWork(treeID: UUID, lastRepotted: Date, workTypeID: UUID) {
        let calendar = Calendar.current
        if let existing = lastRepotDate(for: treeID) {
            if calendar.isDate(existing, inSameDayAs: lastRepotted) || existing > lastRepotted {
                return
            }
        }
        let record = WorkRecord(
            workTypeID: workTypeID,
            treeIDs: [treeID],
            performedAt: lastRepotted,
            notes: "Last repotted (recorded on tree)"
        )
        workRecords.insert(record, at: 0)
        enqueueWorkCloudKitIfNeeded(id: record.id)
    }

    /// Seed batches that currently reference this Soil Mix.
    func seedBatches(usingSoilMix mixID: UUID) -> [SeedBatch] {
        orderedSeedBatches.filter { $0.soilMixID == mixID }
    }

    /// Retired: live library is always on this iPhone. CloudKit syncs records; Drive is not the working disk.
    @MainActor
    func moveLocalLibraryToICloud() async throws {
        MobileLibraryStore.migrateToLocalOnlyLibraryIfNeeded()
        NotificationCenter.default.post(name: .bonsaiMobileLibraryLocationDidChange, object: nil)
    }

    /// Retired: live library is always on this iPhone. CloudKit syncs records; Drive is not the working disk.
    @MainActor
    func openSharedICloudLibrary(forceRedownloadTrees: Bool = true) async throws {
        MobileLibraryStore.migrateToLocalOnlyLibraryIfNeeded()
        UserDefaults.standard.removeObject(forKey: Self.lastAppliedWriterLeaseKey)
        lastAppliedWriterLeaseAt = nil
        lastCatalogDownloadAttemptAt = nil
        lastCatalogZipHealAttemptAt = nil
        catalogSyncBehindMessage = nil
        waitingForICloudLibrary = false
        NotificationCenter.default.post(name: .bonsaiMobileLibraryLocationDidChange, object: nil)
    }

    /// Human-readable session state. No file contents or home-directory paths.
    var libraryStoreDiagnosticLine: String {
        guard let store else { return "No library store" }
        let preference: String
        switch MobileLibraryStore.locationPreference {
        case .local: preference = "This iPhone"
        case .iCloud, .undecided: preference = "This iPhone"
        }
        let session = store.isICloudDrive ? "iCloud" : "This iPhone"
        let container = store.matchesExpectedICloudContainer ? "yes" : "no"
        let fileState: String
        switch store.treesFileState() {
        case .ready: fileState = "ready"
        case .missing: fileState = "missing"
        case .notReady: fileState = "not downloaded"
        }
        let source: String
        if Self.isDemoSampleCatalog(trees) {
            source = "demo"
        } else if trees.isEmpty {
            source = "none"
        } else if store.isICloudDrive {
            source = "iCloud"
        } else {
            source = "This iPhone"
        }
        var line =
            "Preference \(preference) · session \(session) · container \(container) · Trees.json \(fileState) · \(trees.count) loaded from \(source)"
        if let lease = store.loadWriterLeaseIfPresent(), let remote = lease.treeCount {
            line += " · Mac lease \(remote)/\(lease.myTreesCount ?? 0)"
        } else if let stamp = store.loadCatalogSyncStamp() {
            line += " · Mac stamp \(stamp.treeCount)/\(stamp.myTreesCount)"
        }
        if let catalogSyncBehindMessage {
            line += " — \(catalogSyncBehindMessage)"
        }
        return line
    }

    /// Whether the shared iCloud package already has trees (for replace confirmation).
    static func iCloudPackageHasTrees() async -> Bool {
        guard let iCloud = await MobileLibraryStore.iCloudDrive() else { return false }
        let url = iCloud.rootURL.appendingPathComponent(MobileLibraryPackageLayout.treesFileName)
        guard
            let rootObj = try? JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any],
            let trees = rootObj["trees"] as? [Any]
        else { return false }
        return !trees.isEmpty
    }

    /// Creates a dated store-method ZIP of the on-disk library package for sharing.
    /// Same file name pattern as Mac: `Bonsai World Library yyyy-MM-dd.zip`.
    func prepareLibraryExportPackage() throws -> URL {
        guard let store else {
            throw CocoaError(.fileNoSuchFile)
        }
        persistAll()
        ensureBotanicalCatalogFileForExport()
        let zipURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                MobileLibraryBackupValidation.suggestedZipFileName(),
                isDirectory: false
            )
        try MobileStoredZip.zipDirectory(store.rootURL, to: zipURL)
        MobileLibraryBackupReminder.noteBackupCompleted()
        return zipURL
    }

    /// Inspects a ZIP / folder for restore UI (tree count + incomplete-catalog rejection).
    func previewLibraryImport(from url: URL) throws -> (treeCount: Int, packageRoot: URL, staging: URL) {
        let fm = FileManager.default
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }

        let staging = fm.temporaryDirectory
            .appendingPathComponent("bonsai-ios-import-\(UUID().uuidString)", isDirectory: true)

        var isDirectory: ObjCBool = false
        guard fm.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            throw MobileStoredZipError.invalidArchive
        }

        do {
            if isDirectory.boolValue {
                try fm.copyItem(at: url, to: staging)
            } else if url.pathExtension.lowercased() == "zip" {
                try fm.createDirectory(at: staging, withIntermediateDirectories: true)
                try MobileStoredZip.unzip(url, to: staging)
            } else {
                throw MobileStoredZipError.invalidArchive
            }
            let packageRoot = try resolvePackageRoot(in: staging)
            try MobileLibraryBackupValidation.rejectIncompleteCatalogOnlyBackup(at: packageRoot)
            let treesURL = packageRoot.appendingPathComponent(MobileLibraryPackageLayout.treesFileName)
            guard fm.fileExists(atPath: treesURL.path) else {
                throw MobileStoredZipError.missingTreesFile
            }
            let count = MobileLibraryBackupValidation.countTrees(in: packageRoot)
            return (count, packageRoot, staging)
        } catch {
            try? fm.removeItem(at: staging)
            throw error
        }
    }

    /// Applies an already-inspected package (from ``previewLibraryImport``). Caller removes `staging`.
    func applyLibraryImport(
        packageRoot: URL,
        sections: Set<MobileLibraryRestoreSection>
    ) throws {
        guard let store else {
            throw CocoaError(.fileNoSuchFile)
        }
        guard !sections.isEmpty else {
            throw MobileLibraryBackupValidationError.noSectionsSelected
        }
        try MobileLibraryBackupValidation.rejectIncompleteCatalogOnlyBackup(at: packageRoot)

        if sections == Set(MobileLibraryRestoreSection.allCases) {
            try store.wipePackage()
            try copyPackageContents(from: packageRoot, to: store.rootURL)
        } else {
            try applySelectiveRestore(from: packageRoot, to: store.rootURL, sections: sections)
        }
        emptyTreesLibraryAcknowledged = true
        reloadFromDisk()
    }

    /// Full replace from a ZIP / folder (no section UI).
    func importLibraryPackage(from url: URL) throws {
        let preview = try previewLibraryImport(from: url)
        defer { try? FileManager.default.removeItem(at: preview.staging) }
        try applyLibraryImport(
            packageRoot: preview.packageRoot,
            sections: Set(MobileLibraryRestoreSection.allCases)
        )
    }

    private func applySelectiveRestore(
        from sourceRoot: URL,
        to destinationRoot: URL,
        sections: Set<MobileLibraryRestoreSection>
    ) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: destinationRoot, withIntermediateDirectories: true)
        for section in sections {
            for relative in section.relativeFiles {
                let source = sourceRoot.appendingPathComponent(relative, isDirectory: false)
                guard fm.fileExists(atPath: source.path) else { continue }
                let dest = destinationRoot.appendingPathComponent(relative, isDirectory: false)
                try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
                if fm.fileExists(atPath: dest.path) {
                    try fm.removeItem(at: dest)
                }
                try fm.copyItem(at: source, to: dest)
            }
            for relative in section.relativeFolders {
                let source = sourceRoot.appendingPathComponent(relative, isDirectory: true)
                var isDirectory: ObjCBool = false
                guard fm.fileExists(atPath: source.path, isDirectory: &isDirectory),
                      isDirectory.boolValue
                else { continue }
                let dest = destinationRoot.appendingPathComponent(relative, isDirectory: true)
                if fm.fileExists(atPath: dest.path) {
                    try fm.removeItem(at: dest)
                }
                try fm.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
                try fm.copyItem(at: source, to: dest)
            }
        }
    }

    private func resolvePackageRoot(in staging: URL) throws -> URL {
        let fm = FileManager.default
        let direct = staging.appendingPathComponent(MobileLibraryPackageLayout.treesFileName)
        if fm.fileExists(atPath: direct.path) { return staging }
        let children = try fm.contentsOfDirectory(
            at: staging,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        for child in children {
            let trees = child.appendingPathComponent(MobileLibraryPackageLayout.treesFileName)
            if fm.fileExists(atPath: trees.path) { return child }
        }
        throw MobileStoredZipError.missingTreesFile
    }

    private func copyPackageContents(from sourceRoot: URL, to destinationRoot: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: destinationRoot, withIntermediateDirectories: true)
        let children = try fm.contentsOfDirectory(
            at: sourceRoot,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        for child in children {
            let dest = destinationRoot.appendingPathComponent(child.lastPathComponent)
            if fm.fileExists(atPath: dest.path) {
                try fm.removeItem(at: dest)
            }
            try fm.copyItem(at: child, to: dest)
        }
    }

    private func reloadFromDisk() {
        lastLoadError = nil
        lastSaveError = nil
        if let store {
            attachSeasonalAlertsPackage(store)
        }
        loadOrSeed()
        refreshTodayTasksNotification()
        MobileSeasonalAlertsNotifier.sync(
            titles: SeasonalAlertPreferences.activeAlerts(
                trees: trees,
                garden: defaultGarden
            ).map(\.title)
        )
    }

    private func attachSeasonalAlertsPackage(_ store: MobileLibraryStore) {
        SeasonalAlertPreferences.packagePersistence = .init(
            load: {
                try? store.loadSeasonalAlerts()
            },
            save: { file in
                try? store.saveSeasonalAlerts(file)
            }
        )
        SeasonalAlertPreferences.loadFromPackageIfPresent()
        SeasonalAlertPreferences.persistToPackage()
    }

    /// Single-writer warning when this library is on iCloud (A1 / S3).
    var foreignWriterWarningText: String? {
        store?.foreignWriterWarning()
    }

    /// Settings → Write anyway for one minute despite a foreign lease (S3).
    func allowLibraryWriteDespiteForeignLease() {
        store?.allowLibraryWriteDespiteForeignLease()
    }

    /// Updates Settings → User Profile name (Mac-compatible UserProfile.json).
    func setGrowerName(_ name: String) {
        growerName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        persistProfile()
    }

    /// Updates Settings → User Profile email.
    func setGrowerEmail(_ email: String) {
        growerEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        persistProfile()
    }

    /// Schedules or clears Today Tasks local digests (``CareDigestSlotStore`` times).
    func refreshTodayTasksNotification() {
        refreshCareNotifications()
    }

    /// Schedules or clears Today + Overdue local digests (``CareDigestSlotStore`` times).
    func refreshCareNotifications() {
        MobileTodayTasksNotifier.sync(
            todayCount: notificationTasks(due: .today, channel: .onPhone).count,
            overdueCount: notificationTasks(due: .overdue, channel: .onPhone).count
        )
        MobileSeasonalAlertsNotifier.sync(
            titles: SeasonalAlertPreferences.activeAlerts(
                trees: trees,
                garden: defaultGarden
            ).map(\.title)
        )
    }

    /// Pending tasks filtered by My World → Notifications delivery (work type + Care system).
    func notificationTasks(
        due horizon: MobileTasksHorizon,
        channel: NotificationDeliveryMode
    ) -> [MobileTaskItem] {
        pendingTasks(due: horizon).filter { item in
            allowsNotification(item, channel: channel)
        }
    }

    private func allowsNotification(_ item: MobileTaskItem, channel: NotificationDeliveryMode) -> Bool {
        let workMode = MobileNotificationPreferences.delivery(forWorkTypeID: item.workTypeID)
        guard matchesChannel(workMode, channel: channel) else { return false }

        if let kind = systemKind(for: item) {
            let kindMode = MobileNotificationPreferences.delivery(forSystemKind: kind)
            return matchesChannel(kindMode, channel: channel)
        }
        return true
    }

    private func matchesChannel(
        _ mode: NotificationDeliveryMode,
        channel: NotificationDeliveryMode
    ) -> Bool {
        switch channel {
        case .off:
            return false
        case .inAppOnly:
            return mode.showsInApp
        case .onPhone:
            return mode.showsOnPhone
        }
    }

    private func systemKind(for item: MobileTaskItem) -> CareTaskSystemKind? {
        if let taskID = item.careTaskID {
            return task(id: taskID)?.systemKind
        }
        // Schedule occurrences use ``CareScheduleSystemKind`` (e.g. autoRepotting);
        // work-type delivery still applies via ``workTypeID``.
        return nil
    }

    /// Schedules weather-care local alerts from current Open-Meteo risks (needs Garden Position).
    @MainActor
    func refreshWeatherAlertsNotification(using weather: MobileWeatherService) {
        let garden = defaultGarden
        let hasPosition = garden?.latitude != nil && garden?.longitude != nil
        MobileWeatherBackgroundRefresh.rememberGardenPosition(
            latitude: garden?.latitude,
            longitude: garden?.longitude
        )
        let risks = weather.snapshot.map { WeatherRiskAssessment.todaysRisks(for: $0) } ?? []
        MobileWeatherAlertsNotifier.sync(risks: risks, hasGardenPosition: hasPosition)
        MobileWeatherBackgroundRefresh.schedule()
    }

    /// Wipes the **On This iPhone** library to an empty catalog (Mac Empty Personal parity).
    /// Never touches the shared iCloud library. Keeps Reference Data / Botanical / Pot Brands when present.
    func resetLibraryToEmpty() {
        MobileLibraryStore.locationPreference = .local
        let local: MobileLibraryStore
        if let store, !store.isICloudDrive {
            local = store
        } else {
            local = MobileLibraryStore.applicationSupport()
        }
        do {
            let keptReference = try? local.loadReferenceCatalog()
            let keptBotanical = try? local.loadBotanicalCatalog()
            let keptBrands = try? local.loadPotBrandsAndMakers()

            try local.wipePackage()

            let emptyTrees = try LibraryTreesCatalog.encode([])
            try local.saveRawPackageFile(
                relativePath: MobileLibraryPackageLayout.treesFileName,
                data: emptyTrees,
                allowEmptyOverwrite: true
            )
            if let zipData = try? LibraryTreesCatalogZip.makeArchive(treesJSON: emptyTrees) {
                try local.saveRawPackageFile(
                    relativePath: MobileLibraryPackageLayout.treesCatalogZipFileName,
                    data: zipData,
                    allowEmptyOverwrite: true
                )
            }
            let stamp = LibraryCatalogSyncStamp.make(from: [], deviceName: UIDevice.current.name)
            let stampData = try LibraryTreesCatalog.makeEncoder().encode(stamp)
            try local.saveRawPackageFile(
                relativePath: MobileLibraryPackageLayout.catalogSyncStampFileName,
                data: stampData,
                allowEmptyOverwrite: true
            )

            try local.saveWork([])
            try local.saveCollections([])
            try local.saveTasks([])
            try local.saveSchedules([])
            try local.saveYamadori(trips: [], finds: [])
            try local.saveSeedBatches([])
            try local.saveNurseryPropagationProjects([])
            try local.saveTreeProjects([])
            try local.savePots([])
            try local.saveDisplayTables([])
            try local.saveGardens([])
            try local.saveLocations([])
            try local.saveInventoryStock([])
            try local.saveUserProfile(MobileUserProfileFile(name: "", email: ""))
            try local.saveImageCatalog([])

            if let keptReference {
                try local.saveReferenceCatalog(keptReference)
            }
            if let keptBotanical {
                try local.saveBotanicalCatalog(keptBotanical)
            }
            if let keptBrands {
                try local.savePotBrandsAndMakers(
                    brands: keptBrands.brands,
                    makers: keptBrands.makers,
                    seedVersion: keptBrands.seedVersion
                )
            }

            emptyTreesLibraryAcknowledged = true
            lastLoadError = nil
            lastSaveError = nil
            NotificationCenter.default.post(name: .bonsaiMobileLibraryLocationDidChange, object: nil)
        } catch {
            lastLoadError = "Bonsai World could not reset the library: \(error.localizedDescription)"
            print(lastLoadError ?? "")
        }
    }

    /// Grower accepted an empty tree catalog (Empty / Continue with empty).
    private(set) var emptyTreesLibraryAcknowledged = false

    func acknowledgeEmptyTreesLibrary() {
        emptyTreesLibraryAcknowledged = true
    }

    /// Loads BotanicalCatalog.json for Settings → Botanical Library.
    func loadBotanicalCatalogFromStore() -> LibraryBotanicalCatalog? {
        guard let store else { return nil }
        return try? store.loadBotanicalCatalog()
    }

    /// Persists Botanical Library edits into the package (ZIP / iCloud).
    func saveBotanicalCatalogToStore(_ catalog: LibraryBotanicalCatalog) {
        guard let store else { return }
        try? store.saveBotanicalCatalog(catalog)
    }

    /// Ensures BotanicalCatalog.json exists before ZIP export (seed when missing).
    private func ensureBotanicalCatalogFileForExport() {
        guard let store else { return }
        if (try? store.loadBotanicalCatalog()) != nil { return }
        let seeded = LibraryBotanicalCatalog(
            schemaVersion: 1,
            genus: GenusPreviewData.all,
            species: SpeciesPreviewData.all,
            cultivars: CultivarPreviewData.all
        )
        try? store.saveBotanicalCatalog(seeded)
    }

    /// Test helper — persist in-memory tree edits through the store.
    func replaceTree(_ tree: Tree) {
        guard let index = trees.firstIndex(where: { $0.id == tree.id }) else { return }
        trees[index] = tree
        persistAll()
    }

    /// Care page mutations (bags / checklists) — keeps `careTasks` file-private setter.
    func mutateCareTasks(_ body: (inout [CareTask]) -> Void) {
        let tasksBefore = careTasks
        body(&careTasks)
        persistAll()
        enqueueCareTaskChangesCloudKitIfNeeded(since: tasksBefore)
        refreshTodayTasksNotification()
    }

    // MARK: - Persistence

    private func loadOrSeed() {
        guard let store else { return }
        do {
            // Live iCloud Drive library is retired — working package is always on-device.
            let preferICloud = false
            if !store.isICloudDrive {
                try store.ensureFolderStructure()
            }
            switch store.treesFileState() {
            case .notReady:
                waitingForICloudLibrary = false
                iCloudCatalogReadyToWrite = false
                if store.isICloudDrive {
                    store.requestFreshTreesDownload()
                    startTreesCatalogLocatorIfNeeded()
                    return
                }
                break
            case .missing where preferICloud:
                waitingForICloudLibrary = false
                iCloudCatalogReadyToWrite = false
                break
            case .missing, .ready:
                waitingForICloudLibrary = false
            }
            if let loadedTrees = try store.loadTrees() {
                let cleaned = Self.treesByRemovingUnspecifiedCultivarBonsaiNames(loadedTrees)
                let baseline = max(
                    trees.count,
                    store.loadCatalogSyncStamp()?.treeCount ?? 0,
                    store.loadWriterLeaseIfPresent()?.treeCount ?? 0
                )
                if LibraryCatalogEvidence.shouldRequireChoiceBeforeAdopting(
                    incomingCount: cleaned.count,
                    baselineCount: baseline
                ) {
                    pendingCatalogAdoption = PendingCatalogAdoption(
                        incomingTrees: cleaned,
                        reason: cleaned.isEmpty ? .incomingEmpty : .incomingShrink
                    )
                    catalogSyncBehindMessage =
                        "Cloud catalog has \(cleaned.count) trees; this phone has \(baseline). Choose before replacing."
                    print(catalogSyncBehindMessage ?? "")
                    waitingForICloudLibrary = false
                    return
                }
                trees = cleaned
                pendingCatalogAdoption = nil
                if rejectDemoCatalogPresentedAsICloud(store: store) {
                    return
                }
                if store.isICloudDrive {
                    try store.ensureFolderStructure()
                }
                // Drive ZIP heal is retired when CloudKit record sync is on (P1).
                if store.isICloudDrive,
                   !LibraryCloudSyncEngine.isEnabled,
                   isLocalCatalogBehindSyncStamp(store: store) {
                    let before = trees.count
                    if applyTreesCatalogZipHeal(store: store) {
                        print("Bonsai World: ZIP heal after load — \(before) → \(trees.count) trees")
                    } else {
                        catalogSyncBehindMessage =
                            "Catalog not updated — phone \(trees.count) trees, Mac expects \(store.expectedRemoteTreeCount() ?? 0). Waiting for TreesCatalog.zip."
                        print(catalogSyncBehindMessage ?? "")
                        store.requestFreshTreesDownload()
                    }
                }
                // Never write a rename pass into iCloud during open. persistAll runs after eligibility.
                if !store.isICloudDrive, trees != loadedTrees {
                    do {
                        try store.saveTrees(trees)
                    } catch {
                        lastLoadError = "Bonsai World could not save renamed trees: \(error.localizedDescription)"
                        print(lastLoadError ?? "")
                    }
                }
                do {
                    workRecords = try store.loadWork() ?? []
                } catch MobileLibraryStoreError.notLocal {
                    requestICloudDownload()
                } catch {
                    workRecords = []
                    lastLoadError = "Bonsai World could not load Work: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let catalog = try store.loadImageCatalog() {
                        imageAssets = Self.imageAssetIndex(catalog)
                    } else if store.isICloudDrive {
                        // Not listed yet on this device — keep the photos already in memory.
                        requestICloudDownload()
                    } else {
                        imageAssets = [:]
                    }
                } catch MobileLibraryStoreError.notLocal {
                    requestICloudDownload()
                } catch {
                    if !store.isICloudDrive {
                        imageAssets = [:]
                    }
                    lastLoadError = "Bonsai World could not load Photos: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                imageJPEGData = [:]
                jpegOrder = []
                do {
                    collections = try store.loadCollections() ?? []
                    ensureSystemSmartCollections()
                    lastLoadError = nil
                } catch MobileLibraryStoreError.notLocal {
                    requestICloudDownload()
                } catch {
                    collections = []
                    lastLoadError = "Bonsai World could not load Collections: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loadedLocations = try store.loadLocations() {
                        locations = Self.annotateMasterSeedLocations(loadedLocations)
                    } else if store.isICloudDrive {
                        locations = []
                    } else {
                        locations = CanonicalLocationID.seedLocations
                        saveSeedFileIfLocal(store: store, name: "Locations") {
                            try store.saveLocations(locations)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    locations = []
                    requestICloudDownload()
                } catch {
                    locations = []
                    lastLoadError = "Bonsai World could not load Locations: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loadedGreenhouses = try store.loadGreenhouses() {
                        greenhouses = loadedGreenhouses
                    } else if store.isICloudDrive {
                        greenhouses = []
                    } else {
                        greenhouses = []
                        saveSeedFileIfLocal(store: store, name: "Greenhouses") {
                            try store.saveGreenhouses(greenhouses)
                        }
                    }
                    _ = restoreGreenhousesFromLocationsForManualCleanupIfNeeded()
                } catch MobileLibraryStoreError.notLocal {
                    greenhouses = []
                    requestICloudDownload()
                } catch {
                    greenhouses = []
                    lastLoadError = "Bonsai World could not load Greenhouses: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loadedPresentations = try store.loadImagePresentations() {
                        replacePresentationRecipes(loadedPresentations)
                    } else {
                        replacePresentationRecipes([])
                    }
                } catch MobileLibraryStoreError.notLocal {
                    replacePresentationRecipes([])
                    requestICloudDownload()
                } catch {
                    replacePresentationRecipes([])
                    lastLoadError = "Bonsai World could not load Presentations: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loadedGardens = try store.loadGardens() {
                        gardens = loadedGardens
                        ensureOneDefaultGarden()
                    } else if store.isICloudDrive {
                        gardens = []
                    } else {
                        gardens = Garden.seedCatalog
                        saveSeedFileIfLocal(store: store, name: "Gardens") {
                            try store.saveGardens(gardens)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    gardens = []
                    requestICloudDownload()
                } catch {
                    gardens = []
                    lastLoadError = "Bonsai World could not load Gardens: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loadedTasks = try store.loadTasks() {
                        careTasks = loadedTasks
                    } else if store.isICloudDrive {
                        careTasks = []
                    } else {
                        careTasks = Self.sampleTasks(for: trees)
                        saveSeedFileIfLocal(store: store, name: "Tasks") {
                            try store.saveTasks(careTasks)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    careTasks = []
                    requestICloudDownload()
                } catch {
                    careTasks = []
                    lastLoadError = "Bonsai World could not load Tasks: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    careSchedules = try store.loadSchedules() ?? []
                } catch MobileLibraryStoreError.notLocal {
                    requestICloudDownload()
                } catch {
                    careSchedules = []
                    lastLoadError = "Bonsai World could not load Schedules: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadYamadori() {
                        yamadoriTrips = loaded.trips
                        yamadoriFinds = loaded.finds
                    } else if store.isICloudDrive {
                        yamadoriTrips = []
                        yamadoriFinds = []
                    } else {
                        yamadoriTrips = []
                        yamadoriFinds = []
                        saveSeedFileIfLocal(store: store, name: "Yamadori") {
                            try store.saveYamadori(trips: yamadoriTrips, finds: yamadoriFinds)
                        }
                    }
                } catch {
                    yamadoriTrips = []
                    yamadoriFinds = []
                    lastLoadError = "Bonsai World could not load Yamadori: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadSeedBatches() {
                        seedBatches = loaded
                    } else if store.isICloudDrive {
                        seedBatches = []
                        requestICloudDownload()
                    } else {
                        seedBatches = []
                        saveSeedFileIfLocal(store: store, name: "Seed Batches") {
                            try store.saveSeedBatches(seedBatches)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    seedBatches = []
                    requestICloudDownload()
                } catch {
                    seedBatches = []
                    lastLoadError = "Bonsai World could not load Seed Batches: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadJournalEntries() {
                        journalEntries = loaded
                    } else if store.isICloudDrive {
                        journalEntries = []
                        requestICloudDownload()
                    } else {
                        journalEntries = []
                        saveSeedFileIfLocal(store: store, name: "Journal") {
                            try store.saveJournalEntries(journalEntries)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    journalEntries = []
                    requestICloudDownload()
                } catch {
                    journalEntries = []
                    lastLoadError = "Bonsai World could not load Journal: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadSoilStockFile() {
                        soilStockItems = loaded.items
                        soilStockPreferences = loaded.preferences
                    } else if store.isICloudDrive {
                        soilStockItems = []
                        soilStockPreferences = SoilInventoryPreferences()
                        requestICloudDownload()
                    } else {
                        soilStockItems = []
                        soilStockPreferences = SoilInventoryPreferences()
                        saveSeedFileIfLocal(store: store, name: "Soil Stock") {
                            try store.saveSoilStockFile(
                                items: soilStockItems,
                                preferences: soilStockPreferences
                            )
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    soilStockItems = []
                    soilStockPreferences = SoilInventoryPreferences()
                    requestICloudDownload()
                } catch {
                    soilStockItems = []
                    soilStockPreferences = SoilInventoryPreferences()
                    lastLoadError = "Bonsai World could not load Soil Stock: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadSoilMixes(), !loaded.isEmpty {
                        soilMixes = loaded
                    } else if store.isICloudDrive {
                        soilMixes = []
                    } else {
                        soilMixes = SoilMixCatalogSeed.all
                        saveSeedFileIfLocal(store: store, name: "Soil Mixes") {
                            try store.saveSoilMixes(soilMixes)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    soilMixes = []
                    requestICloudDownload()
                } catch {
                    soilMixes = store.isICloudDrive ? [] : SoilMixCatalogSeed.all
                    lastLoadError = "Bonsai World could not load Soil Mixes: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadReferenceCatalog() {
                        referenceCatalog = loaded
                        ensureToolReferenceCatalogSeeded(store: store)
                    } else if store.isICloudDrive {
                        referenceCatalog = .seededFromPreview()
                    } else {
                        referenceCatalog = .seededFromPreview()
                        saveSeedFileIfLocal(store: store, name: "Reference Data") {
                            try store.saveReferenceCatalog(referenceCatalog)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    referenceCatalog = .seededFromPreview()
                    requestICloudDownload()
                } catch {
                    referenceCatalog = .seededFromPreview()
                    lastLoadError = "Bonsai World could not load Reference Data: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadInventoryStock() {
                        inventoryStock = loaded
                    } else if store.isICloudDrive {
                        inventoryStock = []
                    } else {
                        inventoryStock = []
                        saveSeedFileIfLocal(store: store, name: "Inventory") {
                            try store.saveInventoryStock(inventoryStock)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    inventoryStock = []
                    requestICloudDownload()
                } catch {
                    inventoryStock = []
                    lastLoadError = "Bonsai World could not load Inventory: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadEconomyLedger() {
                        economyLedgerEntries = loaded
                    } else if store.isICloudDrive {
                        economyLedgerEntries = []
                    } else {
                        economyLedgerEntries = []
                        saveSeedFileIfLocal(store: store, name: "Economy Ledger") {
                            try store.saveEconomyLedger(economyLedgerEntries)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    economyLedgerEntries = []
                    requestICloudDownload()
                } catch {
                    economyLedgerEntries = []
                    lastLoadError = "Bonsai World could not load Economy Ledger: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadPots() {
                        pots = loaded
                    } else if store.isICloudDrive {
                        pots = []
                    } else {
                        pots = []
                        saveSeedFileIfLocal(store: store, name: "Pots") {
                            try store.savePots(pots)
                        }
                    }
                    let beforePurge = pots.count
                    pots.removeAll { LibraryCloudKitSchema.obsoletePotIDs.contains($0.id) }
                    if pots.count != beforePurge {
                        try? store.savePots(pots)
                    }
                } catch MobileLibraryStoreError.notLocal {
                    pots = []
                    requestICloudDownload()
                } catch {
                    pots = []
                    lastLoadError = "Bonsai World could not load Pots: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadDisplayTables() {
                        displayTables = loaded
                    } else if store.isICloudDrive {
                        displayTables = []
                    } else {
                        displayTables = []
                        saveSeedFileIfLocal(store: store, name: "Display Tables") {
                            try store.saveDisplayTables(displayTables)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    displayTables = []
                    requestICloudDownload()
                } catch {
                    displayTables = []
                    lastLoadError = "Bonsai World could not load Tables: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadNurseryPropagationProjects() {
                        nurseryPropagationProjects = loaded
                    } else if store.isICloudDrive {
                        nurseryPropagationProjects = []
                    } else {
                        nurseryPropagationProjects = []
                        saveSeedFileIfLocal(store: store, name: "Nursery Propagation") {
                            try store.saveNurseryPropagationProjects(nurseryPropagationProjects)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    nurseryPropagationProjects = []
                    requestICloudDownload()
                } catch {
                    nurseryPropagationProjects = []
                    lastLoadError = "Bonsai World could not load Nursery Propagation: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                do {
                    if let loaded = try store.loadTreeProjects() {
                        treeProjects = loaded
                    } else if store.isICloudDrive {
                        treeProjects = []
                    } else {
                        treeProjects = []
                        saveSeedFileIfLocal(store: store, name: "Projects") {
                            try store.saveTreeProjects(treeProjects)
                        }
                    }
                } catch MobileLibraryStoreError.notLocal {
                    treeProjects = []
                    requestICloudDownload()
                } catch {
                    treeProjects = []
                    lastLoadError = "Bonsai World could not load Projects: \(error.localizedDescription)"
                    print(lastLoadError ?? "")
                }
                loadOrSeedPotBrands(store: store)
                do {
                    if let profile = try store.loadUserProfile() {
                        growerName = profile.name
                        growerEmail = profile.email
                    }
                } catch {
                    // Keep in-memory profile if file is corrupt.
                }
                migrateTreeStagesVocabularyIfNeeded()
                syncSpeciesCare()
                refreshTodayTasksNotification()
            } else if preferICloud {
                // Missing Trees.json on iCloud — wait. Never seed trees into the shared library.
                waitingForICloudLibrary = trees.isEmpty
                iCloudCatalogReadyToWrite = false
                store.requestFreshTreesDownload()
                print("Bonsai World: iCloud Trees.json missing — waiting (will not seed)")
                return
            } else {
                trees = []
                workRecords = []
                collections = []
                locations = CanonicalLocationID.seedLocations
                gardens = Garden.seedCatalog
                careTasks = []
                careSchedules = []
                yamadoriTrips = []
                yamadoriFinds = []
                seedBatches = []
                soilMixes = []
                inventoryStock = []
                economyLedgerEntries = []
                pots = []
                displayTables = []
                nurseryPropagationProjects = []
                treeProjects = []
                potBrands = PotBrandPreviewData.all
                potMakers = PotBrandPreviewData.makers
                potBrandsSeedVersion = PotBrandPreviewData.seedVersion
                imageAssets = [:]
                imageJPEGData = [:]
                ensureSystemSmartCollections()
                persistAll()
                syncSpeciesCare()
                refreshTodayTasksNotification()
            }
        } catch MobileLibraryStoreError.notLocal {
            waitingForICloudLibrary = trees.isEmpty
            iCloudCatalogReadyToWrite = false
            store.requestFreshTreesDownload()
            return
        } catch {
            let message = "Bonsai World could not load the local library: \(error.localizedDescription)"
            lastLoadError = message
            print(message)
            // On iCloud, keep whatever is already in memory — a decode/read failure is not an empty library.
            if store.isICloudDrive, !trees.isEmpty {
                return
            }
            trees = []
            workRecords = []
            collections = []
            locations = []
            gardens = []
            careTasks = []
            careSchedules = []
            yamadoriTrips = []
            yamadoriFinds = []
            seedBatches = []
            soilMixes = []
            inventoryStock = []
            economyLedgerEntries = []
            pots = []
            displayTables = []
            nurseryPropagationProjects = []
            treeProjects = []
            potBrands = []
            potMakers = []
            imageAssets = [:]
            imageJPEGData = [:]
        }
        loadedContentStamp = libraryContentStamp()
        updateICloudWriteEligibility(store: store)
        // Only mark Mac lease applied when local count is not behind stamp/lease.
        if !waitingForICloudLibrary, !isLocalCatalogBehindSyncStamp(store: store) {
            if let lease = store.loadWriterLeaseIfPresent() {
                rememberAppliedWriterLease(lease.updatedAt)
            }
            print("Bonsai World: loaded \(trees.count) trees (myTrees \(myTrees.count), iCloud=\(store.isICloudDrive))")
        } else if store.isICloudDrive, isLocalCatalogBehindSyncStamp(store: store) {
            print(
                "Bonsai World: load incomplete — phone \(trees.count) trees, Mac expects \(store.expectedRemoteTreeCount() ?? 0)"
            )
        }
        if !waitingForICloudLibrary, !imageAssets.isEmpty {
            startDerivativeBackfillIfNeeded()
        }
        if store.isICloudDrive, !waitingForICloudLibrary, !trees.isEmpty {
            hydrateTreePhotosFromCloud()
        }
    }

    /// Loads Pot Brands & Makers; seeds curated catalog when missing or outdated (Mac migration rules).
    /// iCloud: never write during open — missing files stay empty until they download.
    private func loadOrSeedPotBrands(store: MobileLibraryStore) {
        do {
            if let loaded = try store.loadPotBrandsAndMakers() {
                let existingVersion = loaded.seedVersion ?? 0
                let target = PotBrandPreviewData.seedVersion
                if existingVersion >= target || store.isICloudDrive {
                    potBrands = loaded.brands
                    potMakers = loaded.makers
                    potBrandsSeedVersion = loaded.seedVersion
                    return
                }
                let userBrands = loaded.brands.filter { !$0.isSystemSeed }
                let userMakers = loaded.makers.filter { !$0.isSystemSeed }
                var mergedBrands = PotBrandPreviewData.all
                var mergedMakers = PotBrandPreviewData.makers
                let seedBrandIDs = Set(mergedBrands.map(\.id))
                let seedMakerIDs = Set(mergedMakers.map(\.id))
                for brand in userBrands where !seedBrandIDs.contains(brand.id) {
                    mergedBrands.append(brand)
                }
                for maker in userMakers where !seedMakerIDs.contains(maker.id) {
                    if let brandID = maker.brandID {
                        if mergedBrands.contains(where: { $0.id == brandID }) {
                            mergedMakers.append(maker)
                        }
                    } else {
                        mergedMakers.append(maker)
                    }
                }
                potBrands = mergedBrands
                potMakers = mergedMakers
                potBrandsSeedVersion = target
                try store.savePotBrandsAndMakers(
                    brands: potBrands,
                    makers: potMakers,
                    seedVersion: target
                )
            } else if store.isICloudDrive {
                potBrands = []
                potMakers = []
                potBrandsSeedVersion = nil
            } else {
                potBrands = PotBrandPreviewData.all
                potMakers = PotBrandPreviewData.makers
                potBrandsSeedVersion = PotBrandPreviewData.seedVersion
                try store.savePotBrandsAndMakers(
                    brands: potBrands,
                    makers: potMakers,
                    seedVersion: potBrandsSeedVersion
                )
            }
        } catch MobileLibraryStoreError.notLocal {
            potBrands = []
            potMakers = []
            potBrandsSeedVersion = nil
            requestICloudDownload()
        } catch {
            potBrands = store.isICloudDrive ? [] : PotBrandPreviewData.all
            potMakers = store.isICloudDrive ? [] : PotBrandPreviewData.makers
            potBrandsSeedVersion = store.isICloudDrive ? nil : PotBrandPreviewData.seedVersion
            lastLoadError = "Bonsai World could not load Pot Brands & Makers: \(error.localizedDescription)"
            print(lastLoadError ?? "")
        }
    }

    /// Re-reads the library when Mac (or iCloud) has written newer files.
    func refreshFromDiskIfChanged() {
        guard formEditingDepth == 0 else { return }
        pullSharedLibraryFromCloud(forceReload: false)
    }

    /// Call from Field form `onAppear` / `onDisappear` so catalog poll cannot remount the editor.
    func beginFormEditing() {
        formEditingDepth += 1
        if formEditingDepth == 1 {
            refreshTimer?.invalidate()
            refreshTimer = nil
        }
    }

    func endFormEditing() {
        formEditingDepth = max(0, formEditingDepth - 1)
        if formEditingDepth == 0 {
            startLibraryRefresh()
        }
    }

    /// Foreground / stalled-iCloud entry — ask bird for Trees.json and reload when the catalog stamp moves.
    func pullSharedLibraryFromCloud(forceReload: Bool = true) {
        guard let store else { return }
        guard formEditingDepth == 0 else { return }

        // Live Drive preference is retired — stay on the on-device package.
        if MobileLibraryStore.locationPreference != .local {
            MobileLibraryStore.migrateToLocalOnlyLibraryIfNeeded()
        }

        if waitingForICloudLibrary {
            loadOrSeed()
            if waitingForICloudLibrary {
                startTreesCatalogLocatorIfNeeded()
                requestICloudDownload()
                store.requestFreshTreesDownload()
                return
            }
            treesCatalogLocator?.stop()
            rescheduleLibraryRefresh()
            updateCatalogSyncBehindState(store: store)
        }
        promoteDownloadedImages()
        if store.isICloudDrive {
            startMediaLocatorIfNeeded()
            if imageAssets.isEmpty {
                reloadImageCatalogFromStoreIfAvailable()
            }
        }
        if let until = suppressRefreshUntil, Date() < until {
            loadedContentStamp = libraryContentStamp()
            return
        }

        requestICloudDownload()
        CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.catalogSyncStampFileName))
        CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.treesCatalogZipFileName))

        let behindStamp = isLocalCatalogBehindSyncStamp(store: store)

        // Never heal over a pending Delete Tree replace — that resurrects the tree.
        // CloudKit record sync replaces Drive ZIP/lease heal (library-sync-lock P1).
        if store.isICloudDrive,
           !LibraryCloudSyncEngine.isEnabled,
           behindStamp,
           !nextTreesPersistReplacesCatalog {
            if applyTreesCatalogZipHeal(store: store) {
                updateCatalogSyncBehindState(store: store)
                updateICloudWriteEligibility(store: store)
            } else {
                requestCatalogDownloadThrottled(store: store)
                updateCatalogSyncBehindState(store: store)
            }
        }

        if store.isICloudDrive, !LibraryCloudSyncEngine.isEnabled {
            reconcileForeignWriterLease(store: store)
        }
        let stamp = libraryContentStamp()
        guard let stamp else { return }
        if forceReload || stamp != loadedContentStamp {
            reloadFromDisk()
            print("Bonsai World: library reload — \(trees.count) trees (myTrees \(myTrees.count))")
        }
        updateCatalogSyncBehindState(store: store)
    }

    private func isLocalCatalogBehindSyncStamp(store: MobileLibraryStore) -> Bool {
        guard !LibraryCloudSyncEngine.isEnabled else { return false }
        if let remote = store.loadCatalogSyncStamp(),
           remote.isLocalCatalogBehind(localTreeCount: trees.count) {
            return true
        }
        if let lease = store.loadWriterLeaseIfPresent(),
           lease.isLocalCatalogBehind(localTreeCount: trees.count) {
            return true
        }
        return false
    }

    /// Applies `Database/TreesCatalog.zip` when it carries a catalog that matches Mac stamp/lease.
    /// No-op when CloudKit record sync is enabled.
    @discardableResult
    private func applyTreesCatalogZipHeal(store: MobileLibraryStore) -> Bool {
        guard !LibraryCloudSyncEngine.isEnabled else { return false }
        let now = Date()
        if let last = lastCatalogZipHealAttemptAt, now.timeIntervalSince(last) < 4 {
            CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.treesCatalogZipFileName))
            return false
        }
        lastCatalogZipHealAttemptAt = now
        let expected = store.expectedRemoteTreeCount() ?? (trees.count + 3)
        do {
            guard let zipTreesJSON = try store.loadTreesJSONFromCatalogZip() else {
                CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.treesCatalogZipFileName))
                return false
            }
            let healed = try store.replaceTreesJSONFromCatalogHeal(
                zipTreesJSON,
                minimumTreeCount: expected,
                currentLocalCount: trees.count
            )
            trees = Self.treesByRemovingUnspecifiedCultivarBonsaiNames(healed)
            waitingForICloudLibrary = false
            loadedContentStamp = libraryContentStamp()
            if let lease = store.loadWriterLeaseIfPresent() {
                rememberAppliedWriterLease(lease.updatedAt)
            }
            catalogSyncBehindMessage = nil
            updateICloudWriteEligibility(store: store)
            print("Bonsai World: applied TreesCatalog.zip — \(trees.count) trees (expect ≥ \(expected))")
            return !isLocalCatalogBehindSyncStamp(store: store)
        } catch MobileLibraryStoreError.notLocal {
            CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.treesCatalogZipFileName))
            return false
        } catch {
            print("Bonsai World: TreesCatalog.zip heal failed — \(error.localizedDescription)")
            CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.treesCatalogZipFileName))
            return false
        }
    }

    private func updateCatalogSyncBehindState(store: MobileLibraryStore) {
        guard store.isICloudDrive else { return }
        guard !LibraryCloudSyncEngine.isEnabled else {
            catalogSyncBehindMessage = nil
            return
        }
        if let remote = store.loadCatalogSyncStamp(),
           remote.isLocalCatalogBehind(localTreeCount: trees.count) {
            catalogSyncBehindMessage =
                "Catalog not updated — phone \(trees.count) trees, Mac stamp \(remote.treeCount) (\(remote.deviceName)). Healing via TreesCatalog.zip…"
            return
        }
        if let lease = store.loadWriterLeaseIfPresent(),
           lease.isLocalCatalogBehind(localTreeCount: trees.count) {
            catalogSyncBehindMessage =
                "Catalog not updated — phone \(trees.count) trees, Mac lease \(lease.treeCount ?? 0) (\(lease.deviceName)). Healing via TreesCatalog.zip…"
            return
        }
        catalogSyncBehindMessage = nil
    }

    /// When Mac touched the lease, request a download of Trees.json without evicting the local catalog.
    @discardableResult
    private func reconcileForeignWriterLease(store: MobileLibraryStore) -> Bool {
        guard !LibraryCloudSyncEngine.isEnabled else { return false }
        guard let lease = store.loadWriterLeaseIfPresent() else { return false }
        let localName = UIDevice.current.name
        guard lease.deviceName != localName else { return false }
        let previous = lastAppliedWriterLeaseAt ?? .distantPast
        guard lease.updatedAt > previous else { return false }
        print("Bonsai World: Mac lease newer (\(lease.deviceName) @ \(lease.updatedAt)) — requesting Trees.json from iCloud (keeping \(trees.count) trees on screen).")
        requestCatalogDownloadThrottled(store: store)
        return true
    }

    private func requestCatalogDownloadThrottled(store: MobileLibraryStore) {
        let now = Date()
        if let last = lastCatalogDownloadAttemptAt, now.timeIntervalSince(last) < 12 {
            CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.treesCatalogZipFileName))
            return
        }
        lastCatalogDownloadAttemptAt = now
        store.requestFreshTreesDownload()
    }

    private func updateICloudWriteEligibility(store: MobileLibraryStore) {
        guard store.isICloudDrive else {
            iCloudCatalogReadyToWrite = true
            return
        }
        // Behind stamp/lease must not block grower saves (delete / photo). saveTrees
        // still refuses accidental shrinks unless replaceEntireCatalog is set.
        let treesReady = store.treesFileState() == .ready
        iCloudCatalogReadyToWrite =
            treesReady
            && (!trees.isEmpty || nextTreesPersistReplacesCatalog)
    }

    private func saveSeedFileIfLocal(
        store: MobileLibraryStore,
        name: String,
        _ body: () throws -> Void
    ) {
        guard !store.isICloudDrive else { return }
        do {
            try body()
        } catch {
            lastLoadError = "Bonsai World could not save \(name): \(error.localizedDescription)"
            print(lastLoadError ?? "")
        }
    }

    private static func storedLastAppliedWriterLeaseAt() -> Date? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: lastAppliedWriterLeaseKey) != nil else { return nil }
        return Date(timeIntervalSinceReferenceDate: defaults.double(forKey: lastAppliedWriterLeaseKey))
    }

    private func rememberAppliedWriterLease(_ date: Date) {
        let previous = lastAppliedWriterLeaseAt ?? .distantPast
        guard date > previous else { return }
        lastAppliedWriterLeaseAt = date
        UserDefaults.standard.set(date.timeIntervalSinceReferenceDate, forKey: Self.lastAppliedWriterLeaseKey)
    }

    private func startLibraryRefresh() {
        guard store != nil else { return }
        // 3s while waiting for iCloud Trees.json; otherwise 12s to cut getattrlist / bird spam.
        let interval: TimeInterval = waitingForICloudLibrary ? 3 : 12
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.refreshFromDiskIfChanged()
        }
        RunLoop.main.add(timer, forMode: .common)
        refreshTimer = timer
    }

    private func rescheduleLibraryRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        startLibraryRefresh()
    }

    var isUsingICloudDrive: Bool {
        store?.isICloudDrive == true
    }

    /// Standardized iCloud package path for this session. Nil when the store is local.
    var iCloudLibraryRootPath: String? {
        guard let store, store.isICloudDrive else { return nil }
        return store.rootURL.standardizedFileURL.path
    }

    private func startTreesCatalogLocatorIfNeeded() {
        guard store?.isICloudDrive == true, waitingForICloudLibrary else { return }
        if treesCatalogLocator == nil {
            let locator = ICloudTreesCatalogLocator()
            locator.onFoundTreesFile = { [weak self] url in
                DispatchQueue.main.async {
                    self?.handleDiscoveredTreesFile(url)
                }
            }
            treesCatalogLocator = locator
        }
        DispatchQueue.main.async { [weak self] in
            self?.treesCatalogLocator?.start()
        }
        startMediaLocatorIfNeeded()
        Task.detached(priority: .utility) {
            _ = await BonsaiWorldICloudLibrary.resolveLibraryRootURL(timeout: 60)
        }
    }

    private func startMediaLocatorIfNeeded() {
        guard store?.isICloudDrive == true else { return }
        if mediaLocator == nil {
            let locator = ICloudLibraryMediaLocator()
            locator.onCatalogReady = { [weak self] url in
                DispatchQueue.main.async {
                    self?.handleDiscoveredImageCatalog(url)
                }
            }
            locator.onImageListed = { [weak self] _ in
                DispatchQueue.main.async {
                    self?.handleDiscoveredImageFile()
                }
            }
            mediaLocator = locator
        }
        DispatchQueue.main.async { [weak self] in
            self?.mediaLocator?.start()
        }
    }

    private func handleDiscoveredImageCatalog(_ catalogURL: URL) {
        if let root = BonsaiWorldICloudLibrary.libraryRoot(containingPackageFile: catalogURL) {
            BonsaiWorldICloudLibrary.rememberLibraryRootURL(root)
            CloudDownload.requestLibraryMaterialize(
                libraryRoot: root,
                includeOriginals: LibraryCloudSyncEngine.keepFullOriginalsOnPhone
            )
        }
        reloadImageCatalogFromStoreIfAvailable()
    }

    private func handleDiscoveredImageFile() {
        imageRevision += 1
    }

    private func reloadImageCatalogFromStoreIfAvailable() {
        guard let store, store.isICloudDrive else { return }
        store.invalidateUbiquityCache(for: MobileLibraryPackageLayout.imagesCatalogFileName)
        do {
            guard let catalog = try store.loadImageCatalog(), !catalog.isEmpty else { return }
            imageAssets = Self.imageAssetIndex(catalog)
            imageRevision += 1
            print("Bonsai World: loaded Images/Catalog.json — \(catalog.count) photos")
            if !trees.isEmpty {
                hydrateTreePhotosFromCloud()
            }
        } catch MobileLibraryStoreError.notLocal {
            CloudDownload.forceRequest(store.url(for: MobileLibraryPackageLayout.imagesCatalogFileName))
        } catch {
            print("Bonsai World: Images/Catalog.json decode failed — \(error.localizedDescription)")
        }
    }

    private func handleDiscoveredTreesFile(_ treesURL: URL) {
        guard let root = BonsaiWorldICloudLibrary.libraryRoot(containingTreesFile: treesURL) else { return }
        BonsaiWorldICloudLibrary.rememberLibraryRootURL(root)
        CloudDownload.requestLibraryMaterialize(
            libraryRoot: root,
            includeOriginals: LibraryCloudSyncEngine.keepFullOriginalsOnPhone
        )
        guard let store else { return }
        if store.rootURL.standardizedFileURL.path != root.standardizedFileURL.path {
            print("Bonsai World: metadata query root differs from session — reopening iCloud store")
            NotificationCenter.default.post(name: .bonsaiMobileLibraryLocationDidChange, object: nil)
            return
        }
        store.requestFreshTreesDownload()
        loadOrSeed()
        if !waitingForICloudLibrary {
            treesCatalogLocator?.stop()
        }
    }

    private func requestICloudDownload() {
        guard let store, store.isICloudDrive else { return }
        // Must not call startDownloadingUbiquitousItem on the main timer — Simulator XPC hangs the UI.
        // Lists: Catalog + Thumbnails + Previews. Originals only when keep-full is on (P2).
        CloudDownload.requestLibraryMaterialize(
            libraryRoot: store.rootURL,
            includeOriginals: LibraryCloudSyncEngine.keepFullOriginalsOnPhone
        )
        CloudDownload.requestFolders(
            under: store.rootURL,
            relativeFolders: [
                "Database",
                "Images",
                MobileLibraryPackageLayout.imagesThumbnails,
                MobileLibraryPackageLayout.imagesPreviews
            ]
        )
    }

    /// mtime + fileSize (+ lease) so a replaced Trees.json is detected even when bird is slow to bump dates alone.
    private func libraryContentStamp() -> String? {
        guard let store else { return nil }
        let names = [
            MobileLibraryPackageLayout.treesFileName,
            MobileLibraryPackageLayout.catalogSyncStampFileName,
            MobileLibraryPackageLayout.treesCatalogZipFileName,
            BonsaiWorldICloudLibrary.writerLeaseRelativePath,
            MobileLibraryPackageLayout.workFileName,
            MobileLibraryPackageLayout.collectionsFileName,
            MobileLibraryPackageLayout.locationsFileName,
            MobileLibraryPackageLayout.greenhousesFileName,
            MobileLibraryPackageLayout.imagesPresentationsFileName,
            MobileLibraryPackageLayout.gardensFileName,
            MobileLibraryPackageLayout.tasksFileName,
            MobileLibraryPackageLayout.schedulesFileName,
            MobileLibraryPackageLayout.yamadoriFileName,
            MobileLibraryPackageLayout.seedBatchesFileName,
            MobileLibraryPackageLayout.soilMixesFileName,
            MobileLibraryPackageLayout.inventoryStockFileName,
            MobileLibraryPackageLayout.economyLedgerFileName,
            MobileLibraryPackageLayout.potsFileName,
            MobileLibraryPackageLayout.displayTablesFileName,
            MobileLibraryPackageLayout.nurseryPropagationProjectsFileName,
            MobileLibraryPackageLayout.potBrandsFileName,
            MobileLibraryPackageLayout.imagesCatalogFileName,
            MobileLibraryPackageLayout.userProfileFileName,
            MobileLibraryPackageLayout.treeMeasurementHistoryFileName
        ]
        var parts: [String] = []
        for name in names {
            let url = store.url(for: name)
            let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            let mtime = values?.contentModificationDate.map { String($0.timeIntervalSinceReferenceDate) } ?? "-"
            let size = values?.fileSize.map(String.init) ?? "-"
            parts.append("\(name):\(mtime):\(size)")
        }
        return parts.joined(separator: "|")
    }

    private func noteLocalWrite() {
        // Give iCloud time to propagate phone Trees.json / ZIP before a Mac heal or
        // foreground force-pull can reload the previous catalog.
        suppressRefreshUntil = Date().addingTimeInterval(45)
        loadedContentStamp = libraryContentStamp()
    }

    /// Ensures system Smart Collection placeholders exist (same catalog as Mac).
    /// Does not evaluate filter rules. Preserves any existing treeIDs on match.
    private func ensureSystemSmartCollections() {
        let existingByID = Dictionary(uniqueKeysWithValues: collections.map { ($0.id, $0) })
        var changed = false

        for placeholder in SystemSmartCollections.makeCollections() {
            if var existing = existingByID[placeholder.id] {
                let needsUpgrade =
                    existing.type != .smart
                    || existing.name != placeholder.name
                    || existing.smartDefinition == nil
                guard needsUpgrade else { continue }
                existing.type = .smart
                existing.name = placeholder.name
                existing.description = placeholder.description
                existing.icon = placeholder.icon
                existing.color = placeholder.color
                if existing.smartDefinition == nil {
                    existing.smartDefinition = SmartCollectionDefinition()
                }
                if let index = collections.firstIndex(where: { $0.id == existing.id }) {
                    collections[index] = existing
                }
                changed = true
            } else {
                collections.append(placeholder)
                changed = true
            }
        }

        if changed, store != nil {
            do {
                try store?.saveCollections(collections)
                lastSaveError = nil
            } catch {
                reportSaveFailure(error)
            }
        }
    }

    /// Soil stock lines from the shared Mac file. Title is the component name.
    func soilStockChoices() -> [(id: UUID, title: String)] {
        soilStockItems
            .map { item in
                let component = referenceCatalog.soilComponents.first { $0.id == item.componentID }?.name
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let brand = item.brand.trimmingCharacters(in: .whitespacesAndNewlines)
                let title: String
                if !component.isEmpty {
                    title = component
                } else if !brand.isEmpty {
                    title = brand
                } else {
                    title = "Unknown material"
                }
                return (item.id, title)
            }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    enum PotPhotoSlot {
        case identity
        case stamp
    }

    @discardableResult
    func addPhoto(
        toPot potID: UUID,
        slot: PotPhotoSlot,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = pots.firstIndex(where: { $0.id == potID }) else { return nil }
        let becomesPrimary = slot == .identity && pots[index].primaryImageID == nil
        guard let asset = stagePhoto(jpegData: jpegData, width: width, height: height, fileName: fileName, becomesPrimary: becomesPrimary) else {
            return nil
        }
        switch slot {
        case .identity:
            if !pots[index].imageIDs.contains(asset.id) {
                pots[index].imageIDs.append(asset.id)
            }
            if becomesPrimary {
                pots[index].primaryImageID = asset.id
            }
        case .stamp:
            if !pots[index].stampImageIDs.contains(asset.id) {
                pots[index].stampImageIDs.append(asset.id)
            }
        }
        pots[index].modifiedDate = .now
        persistPhoto(asset, jpegData: jpegData)
        enqueuePotCloudKitIfNeeded(id: potID)
        return asset
    }

    func setPrimaryImage(potID: UUID, imageID: UUID) {
        guard let index = pots.firstIndex(where: { $0.id == potID }) else { return }
        guard pots[index].imageIDs.contains(imageID) else { return }
        pots[index].primaryImageID = imageID
        pots[index].modifiedDate = .now
        for id in pots[index].imageIDs {
            imageAssets[id]?.isPrimary = id == imageID
            imageAssets[id]?.modifiedDate = .now
        }
        persistAll()
        enqueuePotCloudKitIfNeeded(id: potID)
    }

    func removePhoto(fromPot potID: UUID, imageID: UUID) {
        guard let index = pots.firstIndex(where: { $0.id == potID }) else { return }
        guard pots[index].imageIDs.contains(imageID) else { return }
        pots[index].imageIDs.removeAll { $0 == imageID }
        if pots[index].primaryImageID == imageID {
            pots[index].primaryImageID = pots[index].imageIDs.first
        }
        pots[index].modifiedDate = .now
        discardImageAsset(id: imageID)
        persistAll()
        enqueuePotCloudKitIfNeeded(id: potID)
    }

    @discardableResult
    func addPhoto(
        toInventoryItem itemID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = inventoryStock.firstIndex(where: { $0.id == itemID }) else { return nil }
        let becomesPrimary = inventoryStock[index].primaryImageID == nil
        guard let asset = stagePhoto(jpegData: jpegData, width: width, height: height, fileName: fileName, becomesPrimary: becomesPrimary) else {
            return nil
        }
        if !inventoryStock[index].imageIDs.contains(asset.id) {
            inventoryStock[index].imageIDs.append(asset.id)
        }
        if becomesPrimary {
            inventoryStock[index].primaryImageID = asset.id
        }
        inventoryStock[index].updatedAt = .now
        persistPhoto(asset, jpegData: jpegData)
        return asset
    }

    @discardableResult
    func addPhoto(
        toSoilStock itemID: UUID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = soilStockItems.firstIndex(where: { $0.id == itemID }) else { return nil }
        let becomesPrimary = soilStockItems[index].primaryImageID == nil
        guard let asset = stagePhoto(
            jpegData: jpegData,
            width: width,
            height: height,
            fileName: fileName,
            becomesPrimary: becomesPrimary
        ) else {
            return nil
        }
        if !soilStockItems[index].imageIDs.contains(asset.id) {
            soilStockItems[index].imageIDs.append(asset.id)
        }
        if becomesPrimary {
            soilStockItems[index].primaryImageID = asset.id
        }
        soilStockItems[index].updatedAt = .now
        persistPhoto(asset, jpegData: jpegData)
        enqueueSoilStockCloudKitIfNeeded(id: itemID)
        return asset
    }

    /// Reference image on one Shaping area. Not the tree gallery.
    @discardableResult
    func addShapingReferencePhoto(
        treeID: UUID,
        area: ShapingAreaID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return nil }
        guard let asset = stagePhoto(jpegData: jpegData, width: width, height: height, fileName: fileName, becomesPrimary: false) else {
            return nil
        }
        var shaping = trees[index].shaping ?? .empty
        if !shaping.didMigrateVision {
            if let vision = trees[index].vision {
                shaping.migrateFromVision(vision)
            }
            shaping.didMigrateVision = true
        }
        var record = shaping.record(for: area)
        if !record.referenceImageIDs.contains(asset.id) {
            record.referenceImageIDs.append(asset.id)
        }
        shaping.setRecord(record, for: area)
        trees[index].shaping = shaping
        trees[index].modifiedDate = .now
        persistPhoto(asset, jpegData: jpegData)
        return asset
    }

    /// Sketch from a tree photo: Images catalog + Shaping link only (not tree Overview gallery).
    @discardableResult
    func addShapingSketchPhoto(
        treeID: UUID,
        area: ShapingAreaID,
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return nil }
        guard let asset = stagePhoto(
            jpegData: jpegData,
            width: width,
            height: height,
            fileName: fileName,
            becomesPrimary: false
        ) else { return nil }
        var shaping = trees[index].shaping ?? .empty
        if !shaping.didMigrateVision {
            if let vision = trees[index].vision {
                shaping.migrateFromVision(vision)
            }
            shaping.didMigrateVision = true
        }
        var record = shaping.record(for: area)
        if !record.referenceImageIDs.contains(asset.id) {
            record.referenceImageIDs.append(asset.id)
        }
        shaping.setRecord(record, for: area)
        trees[index].shaping = shaping
        trees[index].modifiedDate = .now
        persistPhoto(asset, jpegData: jpegData)
        return asset
    }

    /// Removes a sketch / reference photo from the tree gallery and all shaping / vision links.
    func detachShapingSketchPhoto(treeID: UUID, imageID: UUID) {
        guard let index = trees.firstIndex(where: { $0.id == treeID }) else { return }
        trees[index].imageIDs.removeAll { $0 == imageID }
        if trees[index].primaryImageID == imageID {
            trees[index].primaryImageID = trees[index].imageIDs.first
        }
        if var vision = trees[index].vision {
            vision.referenceImageIDs.removeAll { $0 == imageID }
            trees[index].vision = vision
        }
        if var shaping = trees[index].shaping {
            for key in Array(shaping.areas.keys) {
                var record = shaping.areas[key] ?? .empty
                record.referenceImageIDs.removeAll { $0 == imageID }
                shaping.areas[key] = record
            }
            trees[index].shaping = shaping
        }
        trees[index].modifiedDate = .now
        discardImageAsset(id: imageID)
        persistAll()
    }

    /// Adds a JPEG to the Images catalog only (no tree / pot / find link). Used by BonsAI Save to Images.
    @discardableResult
    func addCatalogPhoto(
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String
    ) -> ImageAsset? {
        guard let asset = stagePhoto(
            jpegData: jpegData,
            width: width,
            height: height,
            fileName: fileName,
            becomesPrimary: false
        ) else {
            return nil
        }
        persistPhoto(asset, jpegData: jpegData)
        return asset
    }

    private func stagePhoto(
        jpegData: Data,
        width: Int,
        height: Int,
        fileName: String,
        becomesPrimary: Bool
    ) -> ImageAsset? {
        guard !jpegData.isEmpty else { return nil }
        let id = UUID()
        let now = Date.now
        let asset = ImageAsset(
            id: id,
            fileName: fileName,
            relativePath: ImageAsset.originalsRelativePath(id: id, fileExtension: "jpg"),
            createdDate: now,
            modifiedDate: now,
            fileSize: Int64(jpegData.count),
            width: width,
            height: height,
            isPrimary: becomesPrimary,
            photoDate: now
        )
        imageAssets[id] = asset
        imageJPEGData[id] = jpegData
        return asset
    }

    private func persistPhoto(_ asset: ImageAsset, jpegData: Data) {
        guard let store else { return }
        do {
            try store.saveImageData(jpegData, relativePath: asset.relativePath)
            if let thumb = MobileImageDerivativeEncoder.jpegData(from: jpegData, kind: .thumbnail) {
                try? store.saveImageData(
                    thumb,
                    relativePath: MobileImageDerivativeKind.thumbnail.relativePath(id: asset.id)
                )
                MobileLocalDerivativeStore.save(id: asset.id, kind: .thumbnail, data: thumb)
            }
            if let preview = MobileImageDerivativeEncoder.jpegData(from: jpegData, kind: .preview) {
                try? store.saveImageData(
                    preview,
                    relativePath: MobileImageDerivativeKind.preview.relativePath(id: asset.id)
                )
                MobileLocalDerivativeStore.save(id: asset.id, kind: .preview, data: preview)
            }
            lastSaveError = nil
        } catch {
            reportSaveFailure(error)
            return
        }
        persistAll()
        if !isApplyingCloudKit {
            let savedID = asset.id
            Task { @MainActor [weak self] in
                self?.cloudSyncApplier?.noteLocalImageSaved(id: savedID)
            }
        }
    }

    private func persistCatalogAndTrees() {
        persistAll()
    }

    /// Writes the library already in memory when the app leaves the foreground.
    func saveBeforeLeaving() {
        persistAll()
    }

    private func persistAll() {
        guard let store else { return }
        if store.isICloudDrive, Self.isDemoSampleCatalog(trees) {
            lastSaveError = "Demo catalog was not saved to iCloud."
            print(lastSaveError ?? "")
            return
        }
        if store.isICloudDrive, !iCloudCatalogReadyToWrite {
            lastSaveError = "Bonsai World is still opening the shared iCloud library. Changes were not saved."
            print(lastSaveError ?? "")
            return
        }
        let replaceTrees = nextTreesPersistReplacesCatalog
        do {
            try saveTreesAllowingForeignLeaseRetry(store: store, replaceEntireCatalog: replaceTrees)
            try persistIfResident(store, MobileLibraryPackageLayout.workFileName) {
                try store.saveWork(workRecords)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.collectionsFileName) {
                try store.saveCollections(collections)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.locationsFileName) {
                try persistLocationsIfSafe(store)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.greenhousesFileName) {
                try store.saveGreenhouses(greenhouses)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.gardensFileName) {
                try store.saveGardens(gardens)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.tasksFileName) {
                try store.saveTasks(careTasks)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.schedulesFileName) {
                try store.saveSchedules(careSchedules)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.yamadoriFileName) {
                try persistYamadoriIfSafe(store)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.seedBatchesFileName) {
                try store.saveSeedBatches(seedBatches)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.journalFileName) {
                try store.saveJournalEntries(journalEntries)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.soilStockFileName) {
                try store.saveSoilStockFile(items: soilStockItems, preferences: soilStockPreferences)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.soilMixesFileName) {
                try store.saveSoilMixes(soilMixes)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.referenceCatalogFileName) {
                try store.saveReferenceCatalog(referenceCatalog)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.inventoryStockFileName) {
                try store.saveInventoryStock(inventoryStock)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.economyLedgerFileName) {
                try store.saveEconomyLedger(economyLedgerEntries)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.potsFileName) {
                try store.savePots(pots)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.displayTablesFileName) {
                try store.saveDisplayTables(displayTables)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.nurseryPropagationProjectsFileName) {
                try store.saveNurseryPropagationProjects(nurseryPropagationProjects)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.treeProjectsFileName) {
                try store.saveTreeProjects(treeProjects)
            }
            try persistIfResident(store, MobileLibraryPackageLayout.potBrandsFileName) {
                try persistPotBrandsIfSafe(store)
            }
            try persistImageCatalogIfSafe(store)
            try persistIfResident(store, MobileLibraryPackageLayout.userProfileFileName) {
                try store.saveUserProfile(MobileUserProfileFile(name: growerName, email: growerEmail))
            }
            // Only clear after a full successful persist — otherwise Delete Tree merge-resurrects.
            nextTreesPersistReplacesCatalog = false
            lastSaveError = nil
            noteLocalWrite()
            updateICloudWriteEligibility(store: store)
            updateCatalogSyncBehindState(store: store)
            let dirtyTreeIDs = pendingCloudKitTreeIDs
            pendingCloudKitTreeIDs.removeAll()
            if !isApplyingCloudKit, !dirtyTreeIDs.isEmpty {
                Task { @MainActor [weak self] in
                    for id in dirtyTreeIDs {
                        self?.cloudSyncApplier?.noteLocalTreeSaved(id: id)
                    }
                }
            }
        } catch {
            reportSaveFailure(error)
        }
    }

    /// Grower edits must not wait out a stale Mac lease — take the lease for one minute and retry once.
    private func saveTreesAllowingForeignLeaseRetry(
        store: MobileLibraryStore,
        replaceEntireCatalog: Bool
    ) throws {
        do {
            try store.saveTrees(trees, replaceEntireCatalog: replaceEntireCatalog)
        } catch let error as MobileLibraryStoreError {
            guard case .foreignWriterActive = error else { throw error }
            print("Bonsai World: foreign writer lease blocked save — Write anyway for 1 minute, retrying")
            store.allowLibraryWriteDespiteForeignLease(duration: 60)
            try store.saveTrees(trees, replaceEntireCatalog: replaceEntireCatalog)
        }
    }

    /// Never replace a resident Yamadori catalog with an empty / much smaller in-memory list.
    private func persistYamadoriIfSafe(_ store: MobileLibraryStore) throws {
        if let existing = try store.loadYamadori() {
            let existingFinds = existing.finds.count
            let incomingFinds = yamadoriFinds.count
            if existingFinds > 0, incomingFinds == 0 {
                print("Bonsai World: kept Yamadori.json (\(existingFinds) finds) — phone had none")
                return
            }
            if existingFinds >= 5, incomingFinds * 2 < existingFinds, existingFinds - incomingFinds >= 5 {
                print("Bonsai World: kept Yamadori.json (\(existingFinds) → \(incomingFinds) finds) — refused shrink")
                return
            }
        }
        try store.saveYamadori(trips: yamadoriTrips, finds: yamadoriFinds)
    }

    /// Never replace a resident pot-brand catalog with an empty in-memory list
    /// (iCloud open can leave brands=[] until download finishes).
    private func persistPotBrandsIfSafe(_ store: MobileLibraryStore) throws {
        if potBrands.isEmpty, potMakers.isEmpty,
           let existing = try store.loadPotBrandsAndMakers(),
           !existing.brands.isEmpty || !existing.makers.isEmpty {
            print("Bonsai World: kept PotBrandsAndMakers.json (\(existing.brands.count) brands) — phone had none")
            return
        }
        try store.savePotBrandsAndMakers(
            brands: potBrands,
            makers: potMakers,
            seedVersion: potBrandsSeedVersion ?? PotBrandPreviewData.seedVersion
        )
    }

    /// Never replace a resident locations catalog with an empty in-memory list.
    private func persistLocationsIfSafe(_ store: MobileLibraryStore) throws {
        if locations.isEmpty,
           let existing = try store.loadLocations(),
           !existing.isEmpty {
            print("Bonsai World: kept Locations.json (\(existing.count) locations) — phone had none")
            return
        }
        try store.saveLocations(locations)
    }

    /// Union-merge phone assets into Images/Catalog.json so a larger Mac catalog
    /// cannot drop a photo the grower just added on iPhone.
    private func persistImageCatalogIfSafe(_ store: MobileLibraryStore) throws {
        let incoming = Array(imageAssets.values)
        guard !incoming.isEmpty else { return }
        if store.isICloudDrive {
            switch store.packageFileState(relativePath: MobileLibraryPackageLayout.imagesCatalogFileName) {
            case .ready:
                if let existing = try store.loadImageCatalog() {
                    let merged = Self.mergeImageCatalog(disk: existing, proposed: incoming)
                    for asset in merged {
                        imageAssets[asset.id] = asset
                    }
                    try store.saveImageCatalog(merged)
                    return
                }
            case .missing, .notReady:
                return
            }
        }
        try store.saveImageCatalog(incoming)
    }

    /// Keeps every disk asset and every proposed asset; on id clash prefers newer `modifiedDate`.
    private static func mergeImageCatalog(disk: [ImageAsset], proposed: [ImageAsset]) -> [ImageAsset] {
        var byID = imageAssetIndex(disk)
        for asset in proposed {
            if let existing = byID[asset.id] {
                byID[asset.id] = asset.modifiedDate >= existing.modifiedDate ? asset : existing
            } else {
                byID[asset.id] = asset
            }
        }
        return byID.values.sorted { $0.createdDate < $1.createdDate }
    }

    /// Duplicate ids in a hand-edited Catalog.json keep the newer row instead of trapping.
    private static func imageAssetIndex(_ assets: [ImageAsset]) -> [UUID: ImageAsset] {
        Dictionary(assets.map { ($0.id, $0) }) { lhs, rhs in
            lhs.modifiedDate >= rhs.modifiedDate ? lhs : rhs
        }
    }

    private func persistIfResident(
        _ store: MobileLibraryStore,
        _ relativePath: String,
        _ body: () throws -> Void
    ) throws {
        if store.isICloudDrive {
            switch store.packageFileState(relativePath: relativePath) {
            case .ready:
                break
            case .missing, .notReady:
                return
            }
        }
        try body()
    }

    private func persistProfile() {
        guard let store else { return }
        if store.isICloudDrive, !iCloudCatalogReadyToWrite {
            lastSaveError = "Bonsai World is still opening the shared iCloud library. Changes were not saved."
            print(lastSaveError ?? "")
            return
        }
        do {
            try persistIfResident(store, MobileLibraryPackageLayout.userProfileFileName) {
                try store.saveUserProfile(MobileUserProfileFile(name: growerName, email: growerEmail))
            }
            lastSaveError = nil
        } catch {
            reportSaveFailure(error)
        }
    }

    private func reportSaveFailure(_ error: Error) {
        let message = "Bonsai World could not save the local library: \(error.localizedDescription)"
        lastSaveError = message
        print(message)
    }

    func dismissLastSaveError() {
        lastSaveError = nil
    }

    // MARK: - Sample data

    private static let mapleID = UUID(uuidString: "B2000000-0000-4000-8000-000000000001")!
    private static let juniperID = UUID(uuidString: "B2000000-0000-4000-8000-000000000002")!
    private static let pineID = UUID(uuidString: "B2000000-0000-4000-8000-000000000003")!

    static let sampleTreeIDs: Set<UUID> = [mapleID, juniperID, pineID]

    /// True only for the built-in 3-tree demo set (fixed IDs). A grower’s 3-tree library is not this.
    static func isDemoSampleCatalog(_ trees: [Tree]) -> Bool {
        Set(trees.map(\.id)) == sampleTreeIDs
    }

    /// iCloud selection must not present demo trees as the shared Mac catalog.
    @discardableResult
    private func rejectDemoCatalogPresentedAsICloud(store: MobileLibraryStore) -> Bool {
        // Live iCloud Drive sessions are retired; demo rejection for Drive no longer applies.
        _ = store
        return false
    }

    static let sampleTrees: [Tree] = [
        Tree(
            id: mapleID,
            botanicalName: "Acer palmatum",
            nickname: "Terrace Maple",
            bonsaiName: "ACE-PAL-2020-001",
            healthStatus: .thriving,
            locationID: CanonicalLocationID.altan,
            notes: "Demo tree — refinement stage. Water when the surface starts to dry."
        ),
        Tree(
            id: juniperID,
            botanicalName: "Juniperus chinensis",
            nickname: "Garden Juniper",
            bonsaiName: "JUN-CHI-2018-014",
            healthStatus: .stable,
            locationID: CanonicalLocationID.altan,
            notes: "Demo tree — structural wiring planned for autumn."
        ),
        Tree(
            id: pineID,
            botanicalName: "Pinus sylvestris",
            nickname: "",
            bonsaiName: "PIN-SYL-2015-003",
            healthStatus: .needsAttention,
            locationID: CanonicalLocationID.altan,
            notes: "Demo tree — candle work next spring."
        )
    ]

    static func sampleWork(for trees: [Tree]) -> [WorkRecord] {
        guard let maple = trees.first(where: { $0.id == mapleID }),
              let juniper = trees.first(where: { $0.id == juniperID })
        else { return [] }

        let day: TimeInterval = 24 * 60 * 60
        return [
            WorkRecord(
                workTypeID: CanonicalWorkTypeID.watering,
                treeIDs: [maple.id],
                performedAt: Date().addingTimeInterval(-1 * day),
                notes: "Morning watering."
            ),
            WorkRecord(
                workTypeID: CanonicalWorkTypeID.branchPruning,
                treeIDs: [maple.id],
                performedAt: Date().addingTimeInterval(-12 * day),
                notes: "Light tip prune."
            ),
            WorkRecord(
                workTypeID: CanonicalWorkTypeID.fertilizing,
                treeIDs: [juniper.id],
                performedAt: Date().addingTimeInterval(-5 * day),
                notes: "Organic pellets."
            )
        ]
    }

    /// Demo field Tasks — Overdue + Today so Complete is usable before New Task.
    static func sampleTasks(for trees: [Tree]) -> [CareTask] {
        guard let maple = trees.first(where: { $0.id == mapleID }),
              let juniper = trees.first(where: { $0.id == juniperID }),
              let pine = trees.first(where: { $0.id == pineID })
        else { return [] }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let overdue = calendar.date(byAdding: .day, value: -2, to: today) ?? today.addingTimeInterval(-2 * 24 * 60 * 60)

        return [
            CareTask(
                title: "Water Terrace Maple",
                workTypeID: CanonicalWorkTypeID.watering,
                treeIDs: [maple.id],
                dueDate: today
            ),
            CareTask(
                title: "Fertilize Garden Juniper",
                workTypeID: CanonicalWorkTypeID.fertilizing,
                treeIDs: [juniper.id],
                dueDate: overdue
            ),
            CareTask(
                title: "Check Scots Pine",
                workTypeID: CanonicalWorkTypeID.repotting,
                treeIDs: [pine.id],
                dueDate: today,
                notes: "Assess root health before spring."
            )
        ]
    }
    /// Legacy `GEN-SPE-XXX-YYYY-NNN` → `GEN-SPE-YYYY-NNN`.
    private static func treesByRemovingUnspecifiedCultivarBonsaiNames(_ trees: [Tree]) -> [Tree] {
        trees.map { tree in
            guard let rewritten = TreeNamingService.bonsaiNameByRemovingUnspecifiedCultivar(tree.bonsaiName)
            else { return tree }
            var copy = tree
            copy.bonsaiName = rewritten
            return copy
        }
    }

    /// Marks master location IDs as system seed without touching grower-created rows.
    private static func annotateMasterSeedLocations(_ locations: [Location]) -> [Location] {
        locations.map { location in
            guard CanonicalLocationID.masterSeedIDs.contains(location.id), !location.isSystemSeed else {
                return location
            }
            var copy = location
            copy.isSystemSeed = true
            return copy
        }
    }
}

enum MobileTreePresentation {
    /// List title: nickname → bonsai name → botanical (Part 9.2 — tree name primary).
    static func title(for tree: Tree) -> String {
        let nick = trimmed(tree.nickname)
        if !nick.isEmpty { return nick }
        let code = trimmed(tree.bonsaiName)
        if !code.isEmpty { return code }
        let botanical = trimmed(tree.botanicalName)
        return botanical.isEmpty ? "Untitled Tree" : botanical
    }

    static func botanicalLine(for tree: Tree) -> String {
        trimmed(tree.botanicalName)
    }

    static func bonsaiNameLine(for tree: Tree) -> String {
        trimmed(tree.bonsaiName)
    }

    static func subtitle(for tree: Tree) -> String {
        let botanical = botanicalLine(for: tree)
        if title(for: tree) != botanical, !botanical.isEmpty {
            return botanical
        }
        let bonsai = bonsaiNameLine(for: tree)
        if title(for: tree) != bonsai, !bonsai.isEmpty {
            return bonsai
        }
        return ""
    }

    private static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
