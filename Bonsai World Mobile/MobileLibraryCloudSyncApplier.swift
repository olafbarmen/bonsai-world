//
//  MobileLibraryCloudSyncApplier.swift
//  Bonsai World
//
//  P1 — iPhone side of CloudKit Tree + Image + Garden + Location + Tree Project + Care Task + Care Schedule + Work
//  + Collection + Pot + Yamadori trip + Yamadori Find + SeedBatch + NurseryPropagationProject
//  + JournalEntry + SoilStockItem + SoilMix sync.
//  Local package stays working disk.
//

import Foundation

@MainActor
final class MobileLibraryCloudSyncApplier: LibraryCloudSyncApplying {
    private let library: DemoLibrary
    private let syncEngine: LibraryCloudSyncEngine

    init(library: DemoLibrary, syncEngine: LibraryCloudSyncEngine) {
        self.library = library
        self.syncEngine = syncEngine
    }

    func start() {
        BonsAIDialogCloudBridge.attach(engine: syncEngine)
        syncEngine.start(applier: self)
    }

    func prepareLocalCatalogForOneShotResync() async {
        library.bumpAllPotModifiedDatesForCloudResync()
    }

    func noteLocalTreeSaved(id: UUID) {
        syncEngine.enqueueTreeChange(treeID: id, deleted: false)
    }

    func noteLocalTreeDeleted(id: UUID) {
        syncEngine.enqueueTreeChange(treeID: id, deleted: true)
    }

    func noteLocalImageSaved(id: UUID) {
        syncEngine.enqueueImageChange(imageID: id, deleted: false)
    }

    func noteLocalImageDeleted(id: UUID) {
        syncEngine.enqueueImageChange(imageID: id, deleted: true)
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

    func noteLocalTreesCatalogSaved() {
        syncEngine.enqueueFullTreeSnapshot()
    }

    func snapshotTreesForUpload() async -> [LibraryCloudTreePayload] {
        let encoder = JSONEncoder()
        return library.trees.compactMap { tree in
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
        library.applyCloudKitTreePayloads(payloads)
    }

    func snapshotGardensForUpload() async -> [LibraryCloudGardenPayload] {
        library.cloudKitGardenPayloadsForUpload()
    }

    func applyRemoteGardenPayloads(_ payloads: [LibraryCloudGardenPayload]) async {
        library.applyCloudKitGardenPayloads(payloads)
    }

    func snapshotLocationsForUpload() async -> [LibraryCloudLocationPayload] {
        library.cloudKitLocationPayloadsForUpload()
    }

    func applyRemoteLocationPayloads(_ payloads: [LibraryCloudLocationPayload]) async {
        library.applyCloudKitLocationPayloads(payloads)
    }

    func snapshotTreeProjectsForUpload() async -> [LibraryCloudTreeProjectPayload] {
        library.cloudKitTreeProjectPayloadsForUpload()
    }

    func applyRemoteTreeProjectPayloads(_ payloads: [LibraryCloudTreeProjectPayload]) async {
        library.applyCloudKitTreeProjectPayloads(payloads)
    }

    func snapshotCareTasksForUpload() async -> [LibraryCloudCareTaskPayload] {
        library.cloudKitCareTaskPayloadsForUpload()
    }

    func applyRemoteCareTaskPayloads(_ payloads: [LibraryCloudCareTaskPayload]) async {
        library.applyCloudKitCareTaskPayloads(payloads)
    }

    func snapshotCareSchedulesForUpload() async -> [LibraryCloudCareSchedulePayload] {
        library.cloudKitCareSchedulePayloadsForUpload()
    }

    func applyRemoteCareSchedulePayloads(_ payloads: [LibraryCloudCareSchedulePayload]) async {
        library.applyCloudKitCareSchedulePayloads(payloads)
    }

    func snapshotWorkRecordsForUpload() async -> [LibraryCloudWorkPayload] {
        library.cloudKitWorkPayloadsForUpload()
    }

    func applyRemoteWorkPayloads(_ payloads: [LibraryCloudWorkPayload]) async {
        library.applyCloudKitWorkPayloads(payloads)
    }

    func snapshotCollectionsForUpload() async -> [LibraryCloudCollectionPayload] {
        library.cloudKitCollectionPayloadsForUpload()
    }

    func applyRemoteCollectionPayloads(_ payloads: [LibraryCloudCollectionPayload]) async {
        library.applyCloudKitCollectionPayloads(payloads)
    }

    func snapshotPotsForUpload() async -> [LibraryCloudPotPayload] {
        library.cloudKitPotPayloadsForUpload()
    }

    func applyRemotePotPayloads(_ payloads: [LibraryCloudPotPayload]) async {
        library.applyCloudKitPotPayloads(payloads)
    }

    func snapshotYamadoriForUpload() async -> [LibraryCloudYamadoriPayload] {
        library.cloudKitYamadoriPayloadsForUpload()
    }

    func applyRemoteYamadoriPayloads(_ payloads: [LibraryCloudYamadoriPayload]) async {
        library.applyCloudKitYamadoriPayloads(payloads)
    }

    func snapshotYamadoriFindsForUpload() async -> [LibraryCloudYamadoriFindPayload] {
        library.cloudKitYamadoriFindPayloadsForUpload()
    }

    func applyRemoteYamadoriFindPayloads(_ payloads: [LibraryCloudYamadoriFindPayload]) async {
        library.applyCloudKitYamadoriFindPayloads(payloads)
    }

    func snapshotSeedBatchesForUpload() async -> [LibraryCloudSeedBatchPayload] {
        library.cloudKitSeedBatchPayloadsForUpload()
    }

    func applyRemoteSeedBatchPayloads(_ payloads: [LibraryCloudSeedBatchPayload]) async {
        library.applyCloudKitSeedBatchPayloads(payloads)
    }

    func snapshotNurseryProjectsForUpload() async -> [LibraryCloudNurseryProjectPayload] {
        library.cloudKitNurseryProjectPayloadsForUpload()
    }

    func applyRemoteNurseryProjectPayloads(_ payloads: [LibraryCloudNurseryProjectPayload]) async {
        library.applyCloudKitNurseryProjectPayloads(payloads)
    }

    func snapshotJournalEntriesForUpload() async -> [LibraryCloudJournalEntryPayload] {
        library.cloudKitJournalEntryPayloadsForUpload()
    }

    func applyRemoteJournalEntryPayloads(_ payloads: [LibraryCloudJournalEntryPayload]) async {
        library.applyCloudKitJournalEntryPayloads(payloads)
    }

    func snapshotBonsAIDialogsForUpload() async -> [LibraryCloudBonsAIDialogPayload] {
        return BonsAIDialogStore.shared.cloudSyncPayloads()
    }

    func applyRemoteBonsAIDialogPayloads(_ payloads: [LibraryCloudBonsAIDialogPayload]) async {
        BonsAIDialogStore.shared.applyRemoteCloudPayloads(payloads)
    }

    func snapshotSoilStockForUpload() async -> [LibraryCloudSoilStockPayload] {
        library.cloudKitSoilStockPayloadsForUpload()
    }

    func applyRemoteSoilStockPayloads(_ payloads: [LibraryCloudSoilStockPayload]) async {
        library.applyCloudKitSoilStockPayloads(payloads)
    }

    func snapshotSoilMixesForUpload() async -> [LibraryCloudSoilMixPayload] {
        library.cloudKitSoilMixPayloadsForUpload()
    }

    func applyRemoteSoilMixPayloads(_ payloads: [LibraryCloudSoilMixPayload]) async {
        library.applyCloudKitSoilMixPayloads(payloads)
    }

    func localImageIDsForUpload() async -> [UUID] {
        library.cloudKitImageIDsForUpload()
    }

    func imagePayloadForUpload(imageID: UUID) async -> LibraryCloudImagePayload? {
        library.cloudKitImagePayload(for: imageID)
    }

    func previewJPEGForUpload(imageID: UUID) async -> Data? {
        library.cloudKitPreviewJPEG(for: imageID)
    }

    func applyRemoteImagePayloads(_ payloads: [LibraryCloudImagePayload]) async {
        library.applyCloudKitImagePayloads(payloads)
    }

    func applyRemotePreviewPayloads(_ payloads: [LibraryCloudPreviewPayload]) async {
        library.applyCloudKitPreviewPayloads(payloads)
    }
}
