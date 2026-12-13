//
//  MacLibraryCloudSyncApplier.swift
//  Bonsai World
//
//  P1 — Mac side of CloudKit Tree + Image + Garden + Location + Tree Project + Care Task + Care Schedule + Work
//  + Collection + Pot + Yamadori trip + Yamadori Find + SeedBatch + NurseryPropagationProject
//  + JournalEntry + SoilStockItem + SoilMix sync.
//  Local package stays working disk.
//

import Foundation

@MainActor
final class MacLibraryCloudSyncApplier: LibraryCloudSyncApplying {
    private var treeService: TreeService
    private weak var treeProjectService: TreeProjectService?
    private weak var taskService: TaskService?
    private weak var workService: WorkService?
    private weak var potService: PotService?
    private weak var yamadoriService: YamadoriService?
    private weak var seedBatchService: SeedBatchService?
    private weak var nurseryPropagationService: NurseryPropagationService?
    private weak var journalService: JournalService?
    private weak var soilStockService: SoilStockService?
    private let imageCatalog: ImagePreviewData
    private let storage: StorageService
    private let syncEngine: LibraryCloudSyncEngine
    private let userProfile: UserProfileStore
    private let referenceData: ReferenceDataManager
    private var isApplyingRemoteImages = false

    init(
        treeService: TreeService,
        imageCatalog: ImagePreviewData,
        storage: StorageService,
        syncEngine: LibraryCloudSyncEngine,
        userProfile: UserProfileStore,
        referenceData: ReferenceDataManager
    ) {
        self.treeService = treeService
        self.imageCatalog = imageCatalog
        self.storage = storage
        self.syncEngine = syncEngine
        self.userProfile = userProfile
        self.referenceData = referenceData
    }

    /// Call when the active library session replaces `TreeService`.
    func attach(treeService: TreeService) {
        self.treeService = treeService
    }

    func attach(treeProjectService: TreeProjectService) {
        self.treeProjectService = treeProjectService
    }

    func attach(taskService: TaskService) {
        self.taskService = taskService
    }

    func attach(workService: WorkService) {
        self.workService = workService
    }

    func attach(potService: PotService) {
        self.potService = potService
    }

    func attach(yamadoriService: YamadoriService) {
        self.yamadoriService = yamadoriService
    }

    func attach(seedBatchService: SeedBatchService) {
        self.seedBatchService = seedBatchService
    }

    func attach(nurseryPropagationService: NurseryPropagationService) {
        self.nurseryPropagationService = nurseryPropagationService
    }

    func attach(journalService: JournalService) {
        self.journalService = journalService
    }

    func attach(soilStockService: SoilStockService) {
        self.soilStockService = soilStockService
    }

    func start() {
        imageCatalog.onLocalAssetChanged = { [weak self] imageID, deleted in
            guard let self, !self.isApplyingRemoteImages else { return }
            self.noteLocalImageChanged(id: imageID, deleted: deleted)
        }
        BonsAIDialogCloudBridge.attach(engine: syncEngine)
        syncEngine.start(applier: self)
    }

    var syncStatusSummaryLine: String { syncEngine.statusSummaryLine }

    var syncLastErrorDescription: String? { syncEngine.lastErrorDescription }

    func fetchSyncNow() async {
        await syncEngine.fetchNow()
    }

    func prepareLocalCatalogForOneShotResync() async {
        potService?.bumpAllModifiedDatesForCloudResync()
    }

    func noteLocalTreeSaved(id: UUID) {
        syncEngine.enqueueTreeChange(treeID: id, deleted: false)
    }

    func noteLocalTreeDeleted(id: UUID) {
        syncEngine.enqueueTreeChange(treeID: id, deleted: true)
    }

    func noteLocalGarden(id: UUID, deleted: Bool) {
        syncEngine.enqueueGardenChange(gardenID: id, deleted: deleted)
    }

    func noteLocalLocation(id: UUID, deleted: Bool) {
        syncEngine.enqueueLocationChange(locationID: id, deleted: deleted)
    }

    func noteLocalTreeProject(id: UUID, deleted: Bool) {
        syncEngine.enqueueTreeProjectChange(projectID: id, deleted: deleted)
    }

    func noteLocalCareTask(id: UUID, deleted: Bool) {
        syncEngine.enqueueCareTaskChange(taskID: id, deleted: deleted)
    }

    func noteLocalCareSchedule(id: UUID, deleted: Bool) {
        syncEngine.enqueueCareScheduleChange(scheduleID: id, deleted: deleted)
    }

    func noteLocalWork(id: UUID, deleted: Bool) {
        syncEngine.enqueueWorkChange(workID: id, deleted: deleted)
    }

    func noteLocalCollection(id: UUID, deleted: Bool) {
        syncEngine.enqueueCollectionChange(collectionID: id, deleted: deleted)
    }

    func noteLocalPot(id: UUID, deleted: Bool) {
        syncEngine.enqueuePotChange(potID: id, deleted: deleted)
    }

    func noteLocalYamadori(id: UUID, deleted: Bool) {
        syncEngine.enqueueYamadoriChange(yamadoriID: id, deleted: deleted)
    }

    func noteLocalYamadoriFind(id: UUID, deleted: Bool) {
        syncEngine.enqueueYamadoriFindChange(findID: id, deleted: deleted)
    }

    func noteLocalSeedBatch(id: UUID, deleted: Bool) {
        syncEngine.enqueueSeedBatchChange(seedBatchID: id, deleted: deleted)
    }

    func noteLocalNurseryProject(id: UUID, deleted: Bool) {
        syncEngine.enqueueNurseryProjectChange(nurseryProjectID: id, deleted: deleted)
    }

    func noteLocalJournalEntry(id: UUID, deleted: Bool) {
        syncEngine.enqueueJournalEntryChange(journalEntryID: id, deleted: deleted)
    }

    func noteLocalSoilStock(id: UUID, deleted: Bool) {
        syncEngine.enqueueSoilStockChange(soilStockID: id, deleted: deleted)
    }

    func noteLocalSoilMix(id: UUID, deleted: Bool) {
        syncEngine.enqueueSoilMixChange(soilMixID: id, deleted: deleted)
    }

    func noteLocalImageChanged(id: UUID, deleted: Bool) {
        syncEngine.enqueueImageChange(imageID: id, deleted: deleted)
    }

    func snapshotTreesForUpload() async -> [LibraryCloudTreePayload] {
        let encoder = JSONEncoder()
        return treeService.trees.compactMap { tree in
            guard let data = try? encoder.encode(tree) else { return nil }
            return LibraryCloudTreePayload(
                treeID: tree.id,
                modifiedAt: tree.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteTreePayloads(_ payloads: [LibraryCloudTreePayload]) async {
        guard !payloads.isEmpty else { return }
        let decoder = JSONDecoder()
        var upserts: [Tree] = []
        var deleteIDs: [UUID] = []
        upserts.reserveCapacity(payloads.count)

        for payload in payloads {
            if payload.deleted {
                if treeService.getTree(id: payload.treeID) != nil {
                    deleteIDs.append(payload.treeID)
                }
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Tree.self, from: data)
            else { continue }

            if let local = treeService.getTree(id: remote.id) {
                // Strict newer — equal stamps skip (no catalog rewrite / echo).
                guard remote.modifiedDate > local.modifiedDate else { continue }
            }
            upserts.append(remote)
        }

        guard !upserts.isEmpty || !deleteIDs.isEmpty else { return }
        try? treeService.applyCloudKitTreeBatch(upserts: upserts, deleteIDs: deleteIDs)
    }

    // MARK: - Gardens + Locations

    private static func cloudKitEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func cloudKitDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    func snapshotGardensForUpload() async -> [LibraryCloudGardenPayload] {
        let encoder = Self.cloudKitEncoder()
        return userProfile.gardens.compactMap { garden in
            guard let data = try? encoder.encode(garden) else { return nil }
            return LibraryCloudGardenPayload(
                gardenID: garden.id,
                modifiedAt: garden.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteGardenPayloads(_ payloads: [LibraryCloudGardenPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [Garden] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.gardenID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Garden.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        userProfile.applyRemoteGardens(upserts: upserts, deletedIDs: deletedIDs)
    }

    func snapshotLocationsForUpload() async -> [LibraryCloudLocationPayload] {
        let encoder = Self.cloudKitEncoder()
        return referenceData.locationsForCloudSync.compactMap { location in
            guard let data = try? encoder.encode(location) else { return nil }
            return LibraryCloudLocationPayload(
                locationID: location.id,
                modifiedAt: location.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteLocationPayloads(_ payloads: [LibraryCloudLocationPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [LocationReference] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.locationID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(LocationReference.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        referenceData.applyRemoteLocations(upserts: upserts, deletedIDs: deletedIDs)
    }

    func snapshotTreeProjectsForUpload() async -> [LibraryCloudTreeProjectPayload] {
        let encoder = Self.cloudKitEncoder()
        return (treeProjectService?.projects ?? []).compactMap { project in
            guard let data = try? encoder.encode(project) else { return nil }
            return LibraryCloudTreeProjectPayload(
                projectID: project.id,
                modifiedAt: project.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteTreeProjectPayloads(_ payloads: [LibraryCloudTreeProjectPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [TreeProject] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.projectID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(TreeProject.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        treeProjectService?.applyRemoteTreeProjects(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Care Tasks + Work

    func snapshotCareTasksForUpload() async -> [LibraryCloudCareTaskPayload] {
        let encoder = Self.cloudKitEncoder()
        return (taskService?.tasks ?? []).compactMap { task in
            guard let data = try? encoder.encode(task) else { return nil }
            return LibraryCloudCareTaskPayload(
                taskID: task.id,
                modifiedAt: task.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteCareTaskPayloads(_ payloads: [LibraryCloudCareTaskPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [CareTask] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.taskID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(CareTask.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        taskService?.applyRemoteCareTasks(upserts: upserts, deletedIDs: deletedIDs)
    }

    func snapshotCareSchedulesForUpload() async -> [LibraryCloudCareSchedulePayload] {
        let encoder = Self.cloudKitEncoder()
        return (taskService?.schedules ?? []).compactMap { schedule in
            guard let data = try? encoder.encode(schedule) else { return nil }
            return LibraryCloudCareSchedulePayload(
                scheduleID: schedule.id,
                modifiedAt: schedule.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteCareSchedulePayloads(_ payloads: [LibraryCloudCareSchedulePayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [CareSchedule] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.scheduleID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(CareSchedule.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        taskService?.applyRemoteCareSchedules(upserts: upserts, deletedIDs: deletedIDs)
    }

    func snapshotWorkRecordsForUpload() async -> [LibraryCloudWorkPayload] {
        let encoder = Self.cloudKitEncoder()
        return (workService?.records ?? []).compactMap { record in
            guard let data = try? encoder.encode(record) else { return nil }
            return LibraryCloudWorkPayload(
                workID: record.id,
                modifiedAt: record.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteWorkPayloads(_ payloads: [LibraryCloudWorkPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [WorkRecord] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.workID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(WorkRecord.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        workService?.applyRemoteWork(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Collections (Manual + Favorite Trees)

    func snapshotCollectionsForUpload() async -> [LibraryCloudCollectionPayload] {
        let encoder = Self.cloudKitEncoder()
        return treeService.collections.filter(\.syncsViaCloudKit).compactMap { collection in
            guard let data = try? encoder.encode(collection) else { return nil }
            return LibraryCloudCollectionPayload(
                collectionID: collection.id,
                modifiedAt: collection.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteCollectionPayloads(_ payloads: [LibraryCloudCollectionPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [Collection] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.collectionID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Collection.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        treeService.applyRemoteCollections(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Pots

    func snapshotPotsForUpload() async -> [LibraryCloudPotPayload] {
        let encoder = Self.cloudKitEncoder()
        return (potService?.pots ?? []).compactMap { pot in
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

    func applyRemotePotPayloads(_ payloads: [LibraryCloudPotPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [Pot] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.potID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Pot.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        potService?.applyRemotePots(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Yamadori trips + Finds

    func snapshotYamadoriForUpload() async -> [LibraryCloudYamadoriPayload] {
        let encoder = Self.cloudKitEncoder()
        return (yamadoriService?.records ?? []).compactMap { trip in
            guard let data = try? encoder.encode(trip) else { return nil }
            return LibraryCloudYamadoriPayload(
                yamadoriID: trip.id,
                modifiedAt: trip.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteYamadoriPayloads(_ payloads: [LibraryCloudYamadoriPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [Yamadori] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.yamadoriID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(Yamadori.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        yamadoriService?.applyRemoteYamadori(upserts: upserts, deletedIDs: deletedIDs)
    }

    func snapshotYamadoriFindsForUpload() async -> [LibraryCloudYamadoriFindPayload] {
        let encoder = Self.cloudKitEncoder()
        return (yamadoriService?.finds ?? []).compactMap { find in
            guard let data = try? encoder.encode(find) else { return nil }
            return LibraryCloudYamadoriFindPayload(
                findID: find.id,
                modifiedAt: find.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteYamadoriFindPayloads(_ payloads: [LibraryCloudYamadoriFindPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [YamadoriFind] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.findID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(YamadoriFind.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        yamadoriService?.applyRemoteYamadoriFinds(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Seed batches

    func snapshotSeedBatchesForUpload() async -> [LibraryCloudSeedBatchPayload] {
        let encoder = Self.cloudKitEncoder()
        return (seedBatchService?.batches ?? []).compactMap { batch in
            guard let data = try? encoder.encode(batch) else { return nil }
            return LibraryCloudSeedBatchPayload(
                seedBatchID: batch.id,
                modifiedAt: batch.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteSeedBatchPayloads(_ payloads: [LibraryCloudSeedBatchPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [SeedBatch] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.seedBatchID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(SeedBatch.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        seedBatchService?.applyRemoteSeedBatches(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Nursery propagation

    func snapshotNurseryProjectsForUpload() async -> [LibraryCloudNurseryProjectPayload] {
        let encoder = Self.cloudKitEncoder()
        return (nurseryPropagationService?.projects ?? []).compactMap { project in
            guard let data = try? encoder.encode(project) else { return nil }
            return LibraryCloudNurseryProjectPayload(
                nurseryProjectID: project.id,
                modifiedAt: project.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteNurseryProjectPayloads(_ payloads: [LibraryCloudNurseryProjectPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [NurseryPropagationProject] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.nurseryProjectID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(NurseryPropagationProject.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        nurseryPropagationService?.applyRemoteNurseryProjects(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - Journal

    func snapshotJournalEntriesForUpload() async -> [LibraryCloudJournalEntryPayload] {
        let encoder = Self.cloudKitEncoder()
        return (journalService?.entries ?? []).compactMap { entry in
            guard let data = try? encoder.encode(entry) else { return nil }
            return LibraryCloudJournalEntryPayload(
                journalEntryID: entry.id,
                modifiedAt: entry.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteJournalEntryPayloads(_ payloads: [LibraryCloudJournalEntryPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [JournalEntry] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.journalEntryID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(JournalEntry.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        journalService?.applyRemoteJournalEntries(upserts: upserts, deletedIDs: deletedIDs)
    }

    // MARK: - BonsAI dialogs

    func snapshotBonsAIDialogsForUpload() async -> [LibraryCloudBonsAIDialogPayload] {
        BonsAIDialogStore.shared.cloudSyncPayloads()
    }

    func applyRemoteBonsAIDialogPayloads(_ payloads: [LibraryCloudBonsAIDialogPayload]) async {
        BonsAIDialogStore.shared.applyRemoteCloudPayloads(payloads)
    }

    // MARK: - Soil stock

    func snapshotSoilStockForUpload() async -> [LibraryCloudSoilStockPayload] {
        let encoder = Self.cloudKitEncoder()
        return (soilStockService?.items ?? []).compactMap { item in
            guard let data = try? encoder.encode(item) else { return nil }
            return LibraryCloudSoilStockPayload(
                soilStockID: item.id,
                modifiedAt: item.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteSoilStockPayloads(_ payloads: [LibraryCloudSoilStockPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [SoilStockItem] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.soilStockID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(SoilStockItem.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        soilStockService?.applyRemoteSoilStock(upserts: upserts, deletedIDs: deletedIDs)
    }

    func snapshotSoilMixesForUpload() async -> [LibraryCloudSoilMixPayload] {
        let encoder = Self.cloudKitEncoder()
        return referenceData.soilMixesForCloudSync.compactMap { mix in
            guard let data = try? encoder.encode(mix) else { return nil }
            return LibraryCloudSoilMixPayload(
                soilMixID: mix.id,
                modifiedAt: mix.modifiedDate,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteSoilMixPayloads(_ payloads: [LibraryCloudSoilMixPayload]) async {
        let decoder = Self.cloudKitDecoder()
        var upserts: [SoilMix] = []
        var deletedIDs: [UUID] = []
        for payload in payloads {
            if payload.deleted {
                deletedIDs.append(payload.soilMixID)
                continue
            }
            guard let data = payload.jsonData,
                  let remote = try? decoder.decode(SoilMix.self, from: data)
            else { continue }
            upserts.append(remote)
        }
        guard !upserts.isEmpty || !deletedIDs.isEmpty else { return }
        referenceData.applyRemoteSoilMixes(upserts: upserts, deletedIDs: deletedIDs)
    }

    func localImageIDsForUpload() async -> [UUID] {
        let treePhotoIDs = Set(treeService.trees.flatMap(\.imageIDs))
        let catalogIDs = imageCatalog.allAssets().map(\.id)
        // Primaries first, then other tree photos, then catalog-only.
        var ordered: [UUID] = []
        var seen = Set<UUID>()
        for tree in treeService.trees {
            if let primary = tree.primaryImageID, seen.insert(primary).inserted {
                ordered.append(primary)
            }
        }
        for id in treePhotoIDs where seen.insert(id).inserted {
            ordered.append(id)
        }
        for id in catalogIDs where seen.insert(id).inserted {
            ordered.append(id)
        }
        return ordered
    }

    func imagePayloadForUpload(imageID: UUID) async -> LibraryCloudImagePayload? {
        guard let asset = imageCatalog.asset(id: imageID) else { return nil }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let json = try? encoder.encode(asset)
        let thumb = await thumbnailJPEG(for: asset)
        return LibraryCloudImagePayload(
            imageID: imageID,
            modifiedAt: asset.modifiedDate,
            deleted: false,
            jsonData: json,
            thumbnailJPEG: thumb
        )
    }

    func previewJPEGForUpload(imageID: UUID) async -> Data? {
        guard let asset = imageCatalog.asset(id: imageID) else { return nil }
        if let data = LocalDerivativeStore.load(id: imageID, kind: .preview), !data.isEmpty {
            return data
        }
        let storageID = StorageAssetID(imageID)
        if let data = try? await storage.loadImageDerivative(id: storageID, kind: .preview),
           !data.isEmpty {
            LocalDerivativeStore.save(id: imageID, kind: .preview, data: data)
            return data
        }
        // Build from Original when Preview is missing.
        let ext = Self.fileExtension(from: asset)
        if let original = try? await storage.loadImage(id: storageID, fileExtension: ext),
           let preview = ImageDerivativeEncoder.jpegData(from: original, kind: .preview) {
            LocalDerivativeStore.save(id: imageID, kind: .preview, data: preview)
            try? storage.saveImageDerivative(id: storageID, kind: .preview, data: preview)
            return preview
        }
        return nil
    }

    func applyRemoteImagePayloads(_ payloads: [LibraryCloudImagePayload]) async {
        isApplyingRemoteImages = true
        defer { isApplyingRemoteImages = false }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        for payload in payloads {
            if payload.deleted {
                await deleteLocalImageCompletely(id: payload.imageID)
                continue
            }
            if let data = payload.thumbnailJPEG, !data.isEmpty {
                LocalDerivativeStore.save(id: payload.imageID, kind: .thumbnail, data: data)
                try? storage.saveImageDerivative(
                    id: StorageAssetID(payload.imageID),
                    kind: .thumbnail,
                    data: data
                )
            }
            guard let json = payload.jsonData,
                  let remote = try? decoder.decode(ImageAsset.self, from: json)
            else { continue }
            if let local = imageCatalog.asset(id: remote.id) {
                guard remote.modifiedDate >= local.modifiedDate else { continue }
            }
            imageCatalog.applyRemote(remote)
        }
    }

    func applyRemotePreviewPayloads(_ payloads: [LibraryCloudPreviewPayload]) async {
        isApplyingRemoteImages = true
        defer { isApplyingRemoteImages = false }
        for payload in payloads {
            if payload.deleted {
                try? FileManager.default.removeItem(
                    at: LocalDerivativeStore.fileURL(id: payload.imageID, kind: .preview)
                )
                if let root = storage.libraryPackageRootURL {
                    let url = root.appendingPathComponent(
                        ImageDerivativeKind.preview.relativePath(id: payload.imageID),
                        isDirectory: false
                    )
                    try? FileManager.default.removeItem(at: url)
                }
                continue
            }
            guard let data = payload.previewJPEG, !data.isEmpty else { continue }
            LocalDerivativeStore.save(id: payload.imageID, kind: .preview, data: data)
            try? storage.saveImageDerivative(
                id: StorageAssetID(payload.imageID),
                kind: .preview,
                data: data
            )
        }
    }

    private func thumbnailJPEG(for asset: ImageAsset) async -> Data? {
        let id = asset.id
        if let data = LocalDerivativeStore.load(id: id, kind: .thumbnail), !data.isEmpty {
            return data
        }
        let storageID = StorageAssetID(id)
        if let data = try? await storage.loadImageDerivative(id: storageID, kind: .thumbnail),
           !data.isEmpty {
            LocalDerivativeStore.save(id: id, kind: .thumbnail, data: data)
            return data
        }
        // Build from Preview, then Original (38 catalog rows lack Thumbnail on disk).
        var previewData = LocalDerivativeStore.load(id: id, kind: .preview)
        if previewData == nil {
            previewData = try? await storage.loadImageDerivative(id: storageID, kind: .preview)
        }
        if let preview = previewData,
           let thumb = ImageDerivativeEncoder.jpegData(from: preview, kind: .thumbnail) {
            LocalDerivativeStore.save(id: id, kind: .thumbnail, data: thumb)
            try? storage.saveImageDerivative(id: storageID, kind: .thumbnail, data: thumb)
            return thumb
        }
        let ext = Self.fileExtension(from: asset)
        if let original = try? await storage.loadImage(id: storageID, fileExtension: ext),
           let thumb = ImageDerivativeEncoder.jpegData(from: original, kind: .thumbnail) {
            LocalDerivativeStore.save(id: id, kind: .thumbnail, data: thumb)
            try? storage.saveImageDerivative(id: storageID, kind: .thumbnail, data: thumb)
            return thumb
        }
        return nil
    }

    private func deleteLocalImageCompletely(id: UUID) async {
        let ext: String
        if let asset = imageCatalog.asset(id: id) {
            ext = Self.fileExtension(from: asset)
        } else {
            ext = "jpg"
        }
        imageCatalog.removeRemote(id: id)
        try? await storage.deleteImage(id: StorageAssetID(id), fileExtension: ext)
        try? FileManager.default.removeItem(at: LocalDerivativeStore.fileURL(id: id, kind: .thumbnail))
        try? FileManager.default.removeItem(at: LocalDerivativeStore.fileURL(id: id, kind: .preview))
    }

    private static func fileExtension(from asset: ImageAsset) -> String {
        let fromPath = (asset.relativePath as NSString).pathExtension
        if !fromPath.isEmpty { return fromPath.lowercased() }
        let fromName = (asset.fileName as NSString).pathExtension
        if !fromName.isEmpty { return fromName.lowercased() }
        return "jpg"
    }
}
