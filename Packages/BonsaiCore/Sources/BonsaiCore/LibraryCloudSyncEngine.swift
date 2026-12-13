//
//  LibraryCloudSyncEngine.swift
//  BonsaiCore
//
//  P1 — CKSyncEngine bridge. Local package remains the working disk;
//  CloudKit carries Tree, Image, Garden, Location, Tree Project, Care Task, Care Schedule, Work, Collection,
//  Pot, Yamadori trip, Yamadori Find, SeedBatch, NurseryPropagationProject, JournalEntry, BonsAI dialog, SoilStockItem, and SoilMix record changes between Mac and iPhone.
//

import CloudKit
import Foundation
import Observation
import os

/// Applies remote payloads into the local library. Implemented by each app.
@MainActor
protocol LibraryCloudSyncApplying: AnyObject {
    func applyRemoteTreePayloads(_ payloads: [LibraryCloudTreePayload]) async
    func snapshotTreesForUpload() async -> [LibraryCloudTreePayload]

    func applyRemoteGardenPayloads(_ payloads: [LibraryCloudGardenPayload]) async
    func snapshotGardensForUpload() async -> [LibraryCloudGardenPayload]

    func applyRemoteLocationPayloads(_ payloads: [LibraryCloudLocationPayload]) async
    func snapshotLocationsForUpload() async -> [LibraryCloudLocationPayload]

    func applyRemoteTreeProjectPayloads(_ payloads: [LibraryCloudTreeProjectPayload]) async
    func snapshotTreeProjectsForUpload() async -> [LibraryCloudTreeProjectPayload]

    func applyRemoteCareTaskPayloads(_ payloads: [LibraryCloudCareTaskPayload]) async
    func snapshotCareTasksForUpload() async -> [LibraryCloudCareTaskPayload]

    func applyRemoteCareSchedulePayloads(_ payloads: [LibraryCloudCareSchedulePayload]) async
    func snapshotCareSchedulesForUpload() async -> [LibraryCloudCareSchedulePayload]

    func applyRemoteWorkPayloads(_ payloads: [LibraryCloudWorkPayload]) async
    func snapshotWorkRecordsForUpload() async -> [LibraryCloudWorkPayload]

    /// Manual Collections + Favorite Trees only (see ``Collection/syncsViaCloudKit``).
    func applyRemoteCollectionPayloads(_ payloads: [LibraryCloudCollectionPayload]) async
    func snapshotCollectionsForUpload() async -> [LibraryCloudCollectionPayload]

    func applyRemotePotPayloads(_ payloads: [LibraryCloudPotPayload]) async
    func snapshotPotsForUpload() async -> [LibraryCloudPotPayload]

    func applyRemoteYamadoriPayloads(_ payloads: [LibraryCloudYamadoriPayload]) async
    func snapshotYamadoriForUpload() async -> [LibraryCloudYamadoriPayload]

    func applyRemoteYamadoriFindPayloads(_ payloads: [LibraryCloudYamadoriFindPayload]) async
    func snapshotYamadoriFindsForUpload() async -> [LibraryCloudYamadoriFindPayload]

    func applyRemoteSeedBatchPayloads(_ payloads: [LibraryCloudSeedBatchPayload]) async
    func snapshotSeedBatchesForUpload() async -> [LibraryCloudSeedBatchPayload]

    func applyRemoteNurseryProjectPayloads(_ payloads: [LibraryCloudNurseryProjectPayload]) async
    func snapshotNurseryProjectsForUpload() async -> [LibraryCloudNurseryProjectPayload]

    func applyRemoteJournalEntryPayloads(_ payloads: [LibraryCloudJournalEntryPayload]) async
    func snapshotJournalEntriesForUpload() async -> [LibraryCloudJournalEntryPayload]

    func applyRemoteBonsAIDialogPayloads(_ payloads: [LibraryCloudBonsAIDialogPayload]) async
    func snapshotBonsAIDialogsForUpload() async -> [LibraryCloudBonsAIDialogPayload]

    func applyRemoteSoilStockPayloads(_ payloads: [LibraryCloudSoilStockPayload]) async
    func snapshotSoilStockForUpload() async -> [LibraryCloudSoilStockPayload]

    func applyRemoteSoilMixPayloads(_ payloads: [LibraryCloudSoilMixPayload]) async
    func snapshotSoilMixesForUpload() async -> [LibraryCloudSoilMixPayload]

    func localImageIDsForUpload() async -> [UUID]
    func imagePayloadForUpload(imageID: UUID) async -> LibraryCloudImagePayload?
    func previewJPEGForUpload(imageID: UUID) async -> Data?
    func applyRemoteImagePayloads(_ payloads: [LibraryCloudImagePayload]) async
    func applyRemotePreviewPayloads(_ payloads: [LibraryCloudPreviewPayload]) async

    /// Optional: bump local catalogs before a one-shot resync upload (e.g. all pot `modifiedDate`s).
    func prepareLocalCatalogForOneShotResync() async
}

extension LibraryCloudSyncApplying {
    func prepareLocalCatalogForOneShotResync() async {}
}

struct LibraryCloudTreePayload: Sendable, Equatable {
    var treeID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `Tree` JSON when not deleted.
    var jsonData: Data?
}

struct LibraryCloudGardenPayload: Sendable, Equatable {
    var gardenID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `Garden` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudLocationPayload: Sendable, Equatable {
    var locationID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `Location` / `LocationReference` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudTreeProjectPayload: Sendable, Equatable {
    var projectID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `TreeProject` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudCareTaskPayload: Sendable, Equatable {
    var taskID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `CareTask` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudCareSchedulePayload: Sendable, Equatable {
    var scheduleID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `CareSchedule` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudWorkPayload: Sendable, Equatable {
    var workID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `WorkRecord` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudCollectionPayload: Sendable, Equatable {
    var collectionID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `Collection` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudPotPayload: Sendable, Equatable {
    var potID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `Pot` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudYamadoriPayload: Sendable, Equatable {
    var yamadoriID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `Yamadori` trip JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudYamadoriFindPayload: Sendable, Equatable {
    var findID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `YamadoriFind` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudSeedBatchPayload: Sendable, Equatable {
    var seedBatchID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `SeedBatch` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudNurseryProjectPayload: Sendable, Equatable {
    var nurseryProjectID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `NurseryPropagationProject` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudJournalEntryPayload: Sendable, Equatable {
    var journalEntryID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `JournalEntry` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudBonsAIDialogPayload: Sendable, Equatable {
    var dialogID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Text-only dialog JSON (no photo bytes) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudSoilStockPayload: Sendable, Equatable {
    var soilStockID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `SoilStockItem` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudSoilMixPayload: Sendable, Equatable {
    var soilMixID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `SoilMix` JSON (ISO8601 dates) when not deleted.
    var jsonData: Data?
}

struct LibraryCloudImagePayload: Sendable, Equatable {
    var imageID: UUID
    var modifiedAt: Date
    var deleted: Bool
    /// Full `ImageAsset` JSON when not deleted.
    var jsonData: Data?
    var thumbnailJPEG: Data?
}

struct LibraryCloudPreviewPayload: Sendable, Equatable {
    var imageID: UUID
    var modifiedAt: Date
    var deleted: Bool
    var previewJPEG: Data?
}

/// Distinguishes grower edits from CloudKit applies (avoid echo loops).
enum LibrarySyncOrigin: Sendable {
    case local
    case cloudKit
}

@Observable
@MainActor
final class LibraryCloudSyncEngine: NSObject {
    private static let logger = Logger(
        subsystem: "no.olafbarmen.BonsaiWorld",
        category: "CloudSync"
    )
    private static let stateKey = "bonsai.world.cloudSync.stateSerialization"
    private static let enabledKey = "bonsai.world.cloudSync.enabled"
    /// Cap CKAsset saves per batch so large preview backfills cannot stall the engine.
    private static let maxImageAssetSavesPerBatch = 8
    /// Cap JSON record saves per batch so one tree edit is not stuck behind hundreds of conflicts.
    private static let maxJSONRecordSavesPerBatch = 24

    /// Feature flag — P1 proof on by default when iCloud account is available.
    /// Nonisolated so disk/save paths can skip Drive ZIP/lease/stamp without hopping to MainActor.
    nonisolated static var isEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: enabledKey) == nil { return true }
            return UserDefaults.standard.bool(forKey: enabledKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    /// iPhone: keep full `Images/Originals` on device. Default off — thumbnails/previews only (P2).
    nonisolated static var keepFullOriginalsOnPhone: Bool {
        get { UserDefaults.standard.bool(forKey: LibraryCloudKitSchema.keepFullOriginalsOnPhoneKey) }
        set { UserDefaults.standard.set(newValue, forKey: LibraryCloudKitSchema.keepFullOriginalsOnPhoneKey) }
    }

    private weak var applier: LibraryCloudSyncApplying?
    private var engine: CKSyncEngine?
    private let systemFields = LibraryCloudRecordSystemFieldsStore()
    private(set) var lastErrorDescription: String?
    /// First per-record failure from the last send batch (real cause behind “Failed to send changes”).
    private var lastUnderlyingRecordFailure: String?
    private(set) var isRunning = false
    private(set) var lastSyncedAt: Date?

    /// Short grower-facing sync line for Library Management.
    var statusSummaryLine: String {
        guard Self.isEnabled else { return "CloudKit sync is off." }
        if !isRunning { return "CloudKit sync is not running yet." }
        if let error = lastErrorDescription, !error.isEmpty {
            return "Sync error: \(error)"
        }
        if let at = lastSyncedAt {
            return "Last sync \(at.formatted(date: .abbreviated, time: .shortened))."
        }
        return "CloudKit sync is on."
    }

    /// Prefer the concrete record failure over CKSyncEngine’s generic wrapper.
    private func recordSendFailure(_ error: Error) -> String {
        if let underlying = lastUnderlyingRecordFailure, !underlying.isEmpty {
            return underlying
        }
        return error.localizedDescription
    }
    /// Coalesce rapid enqueue → sendChanges (local save storms).
    private var sendCoalesceTask: Task<Void, Never>?
    /// Skip scenePhase / resume fetch storms that block the UI.
    private var lastFetchNowAt: Date?
    private static let fetchNowMinimumInterval: TimeInterval = 12

    func start(applier: LibraryCloudSyncApplying) {
        guard Self.isEnabled else {
            Self.logger.info("Cloud sync disabled by flag")
            return
        }
        self.applier = applier
        guard engine == nil else { return }

        let didClearCursorForResync = prepareOneShotResyncIfNeeded()

        let container = CKContainer(identifier: LibraryCloudKitSchema.containerIdentifier)
        let configuration = CKSyncEngine.Configuration(
            database: container.privateCloudDatabase,
            stateSerialization: loadState(),
            delegate: self
        )
        let syncEngine = CKSyncEngine(configuration)
        engine = syncEngine
        isRunning = true
        Self.logger.info("CKSyncEngine started")

        syncEngine.state.add(pendingDatabaseChanges: [
            .saveZone(CKRecordZone(zoneID: LibraryCloudKitSchema.zoneID))
        ])

        Task {
            // Full catalog push only after a one-shot resync token bump — not every launch.
            if didClearCursorForResync {
                await applier.prepareLocalCatalogForOneShotResync()
                await enqueueAllLocalTrees()
                await enqueueAllLocalGardens()
                await enqueueAllLocalLocations()
                await enqueueAllLocalTreeProjects()
                await enqueueAllLocalCareTasks()
                await enqueueAllLocalCareSchedules()
                await enqueueAllLocalWorkRecords()
                await enqueueAllLocalCollections()
                await enqueueAllLocalPots()
                for obsoletePotID in LibraryCloudKitSchema.obsoletePotIDs {
                    enqueuePotChange(potID: obsoletePotID, deleted: true)
                }
                await enqueueAllLocalYamadori()
                await enqueueAllLocalYamadoriFinds()
                await enqueueAllLocalSeedBatches()
                await enqueueAllLocalNurseryProjects()
                await enqueueAllLocalJournalEntries()
                await enqueueAllLocalBonsAIDialogs()
                await enqueueAllLocalSoilStock()
                await enqueueAllLocalSoilMixes()
            }
            do {
                try await syncEngine.fetchChanges()
                if didClearCursorForResync {
                    await enqueueUnsentImages()
                }
                try await sendChangesWithRecovery(using: syncEngine)
                lastSyncedAt = Date()
                lastErrorDescription = nil
                lastUnderlyingRecordFailure = nil
            } catch {
                lastErrorDescription = recordSendFailure(error)
                Self.logger.error("Initial sync failed: \(self.lastErrorDescription ?? "", privacy: .public)")
            }
        }
    }

    /// Clears the persisted CKSyncEngine cursor once per token so both devices
    /// re-pull the zone after a Drive/local split left catalogs incomplete.
    @discardableResult
    private func prepareOneShotResyncIfNeeded() -> Bool {
        let defaults = UserDefaults.standard
        let token = LibraryCloudKitSchema.cloudSyncResyncToken
        guard defaults.string(forKey: LibraryCloudKitSchema.cloudSyncResyncTokenKey) != token else {
            return false
        }
        defaults.removeObject(forKey: Self.stateKey)
        defaults.set(token, forKey: LibraryCloudKitSchema.cloudSyncResyncTokenKey)
        Self.logger.info("Cloud sync cursor cleared for resync token \(token, privacy: .public)")
        return true
    }

    func stop() {
        engine = nil
        isRunning = false
        applier = nil
    }

    /// Call after a bulk local catalog save (iPhone persistAll).
    func enqueueFullTreeSnapshot() {
        Task {
            await enqueueAllLocalTrees()
            guard let engine else { return }
            do {
                try await sendChangesWithRecovery(using: engine)
                lastSyncedAt = Date()
                lastErrorDescription = nil
                lastUnderlyingRecordFailure = nil
            } catch {
                lastErrorDescription = recordSendFailure(error)
            }
        }
    }

    /// Call after a local tree create/update/delete.
    func enqueueTreeChange(treeID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.treeRecordID(treeID: treeID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Garden create/update/delete.
    func enqueueGardenChange(gardenID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.gardenRecordID(gardenID: gardenID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Location create/update/delete.
    func enqueueLocationChange(locationID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.locationRecordID(locationID: locationID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Tree Project create/update/delete.
    func enqueueTreeProjectChange(projectID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.treeProjectRecordID(projectID: projectID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Care Task create/update/delete.
    func enqueueCareTaskChange(taskID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.careTaskRecordID(taskID: taskID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Care Schedule create/update/delete.
    func enqueueCareScheduleChange(scheduleID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.careScheduleRecordID(scheduleID: scheduleID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Work record create/update/delete.
    func enqueueWorkChange(workID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.workRecordID(workID: workID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Manual Collection / Favorite Trees create/update/delete.
    /// Other system Smart Collections are ignored — they never sync.
    func enqueueCollectionChange(collectionID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        if SystemSmartCollections.ids.contains(collectionID),
           !SystemSmartCollections.isFavoriteTrees(collectionID) {
            return
        }
        // System IDs are permanent on every device — never delete them from CloudKit.
        if deleted, SystemSmartCollections.ids.contains(collectionID) { return }
        let recordID = LibraryCloudKitSchema.collectionRecordID(collectionID: collectionID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Pot create/update/delete.
    func enqueuePotChange(potID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.potRecordID(potID: potID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Yamadori trip create/update/delete.
    func enqueueYamadoriChange(yamadoriID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.yamadoriRecordID(yamadoriID: yamadoriID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local Yamadori Find create/update/delete.
    func enqueueYamadoriFindChange(findID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.yamadoriFindRecordID(findID: findID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local SeedBatch create/update/delete.
    func enqueueSeedBatchChange(seedBatchID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.seedBatchRecordID(seedBatchID: seedBatchID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local NurseryPropagationProject create/update/delete.
    func enqueueNurseryProjectChange(nurseryProjectID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.nurseryProjectRecordID(nurseryProjectID: nurseryProjectID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local JournalEntry create/update/delete.
    func enqueueJournalEntryChange(journalEntryID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.journalEntryRecordID(journalEntryID: journalEntryID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local BonsAI dialog create/update/delete (Keep on both devices).
    func enqueueBonsAIDialogChange(dialogID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.bonsaiDialogRecordID(dialogID: dialogID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local SoilStockItem create/update/delete.
    func enqueueSoilStockChange(soilStockID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.soilStockRecordID(soilStockID: soilStockID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local SoilMix create/update/delete.
    func enqueueSoilMixChange(soilMixID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let recordID = LibraryCloudKitSchema.soilMixRecordID(soilMixID: soilMixID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [.deleteRecord(recordID)])
            systemFields.remove(recordName: recordID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
        }
        scheduleSendNow()
    }

    /// Call after a local photo create/update/delete.
    func enqueueImageChange(imageID: UUID, deleted: Bool = false) {
        guard let engine else { return }
        let imageIDRecord = LibraryCloudKitSchema.imageRecordID(imageID: imageID)
        let previewID = LibraryCloudKitSchema.imagePreviewRecordID(imageID: imageID)
        if deleted {
            engine.state.add(pendingRecordZoneChanges: [
                .deleteRecord(imageIDRecord),
                .deleteRecord(previewID)
            ])
            systemFields.remove(recordName: imageIDRecord.recordName)
            systemFields.remove(recordName: previewID.recordName)
        } else {
            engine.state.add(pendingRecordZoneChanges: [
                .saveRecord(imageIDRecord),
                .saveRecord(previewID)
            ])
        }
        scheduleSendNow()
    }

    /// Enqueue every local catalog photo that CloudKit has not confirmed yet.
    func enqueueUnsentImages() async {
        guard let engine, let applier else { return }
        let ids = await applier.localImageIDsForUpload()
        guard !ids.isEmpty else { return }
        var changes: [CKSyncEngine.PendingRecordZoneChange] = []
        changes.reserveCapacity(ids.count * 2)
        for id in ids {
            let imageName = LibraryCloudKitSchema.imageRecordID(imageID: id).recordName
            let previewName = LibraryCloudKitSchema.imagePreviewRecordID(imageID: id).recordName
            if !systemFields.hasSystemFields(recordName: imageName) {
                changes.append(.saveRecord(LibraryCloudKitSchema.imageRecordID(imageID: id)))
            }
            if !systemFields.hasSystemFields(recordName: previewName) {
                changes.append(.saveRecord(LibraryCloudKitSchema.imagePreviewRecordID(imageID: id)))
            }
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
        Self.logger.info("Enqueued \(changes.count, privacy: .public) unsent image/preview saves")
    }

    func fetchNow() async {
        guard let engine else { return }
        if let last = lastFetchNowAt,
           Date().timeIntervalSince(last) < Self.fetchNowMinimumInterval {
            return
        }
        lastFetchNowAt = Date()
        do {
            try await engine.fetchChanges()
            try await sendChangesWithRecovery(using: engine)
            lastSyncedAt = Date()
            lastErrorDescription = nil
            lastUnderlyingRecordFailure = nil
        } catch {
            lastErrorDescription = recordSendFailure(error)
        }
    }

    /// Debounce sendChanges so many local enqueues share one round trip.
    private func scheduleSendNow() {
        sendCoalesceTask?.cancel()
        sendCoalesceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            await self?.sendNow()
        }
    }

    private func sendNow() async {
        guard let engine else { return }
        do {
            try await sendChangesWithRecovery(using: engine)
            lastSyncedAt = Date()
            lastErrorDescription = nil
            lastUnderlyingRecordFailure = nil
        } catch {
            lastErrorDescription = recordSendFailure(error)
            Self.logger.error("sendChanges failed: \(self.lastErrorDescription ?? "", privacy: .public)")
        }
    }

    /// `sendChanges` throws on partial batch failure even when `SentRecordZoneChanges`
    /// already requeued `unknownItem` / `serverRecordChanged`. Retry so Sync now clears.
    private static let sendRecoveryAttempts = 4

    private func sendChangesWithRecovery(using engine: CKSyncEngine) async throws {
        var lastError: Error?
        for attempt in 1...Self.sendRecoveryAttempts {
            lastUnderlyingRecordFailure = nil
            do {
                try await engine.sendChanges()
                return
            } catch {
                lastError = error
                let detail = recordSendFailure(error)
                Self.logger.info(
                    "sendChanges attempt \(attempt, privacy: .public)/\(Self.sendRecoveryAttempts, privacy: .public) failed: \(detail, privacy: .public) — retrying"
                )
                if attempt < Self.sendRecoveryAttempts {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                }
            }
        }
        if let lastError { throw lastError }
    }

    private func enqueueAllLocalTrees() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotTreesForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.treeRecordID(treeID: payload.treeID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalGardens() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotGardensForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.gardenRecordID(gardenID: payload.gardenID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalLocations() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotLocationsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.locationRecordID(locationID: payload.locationID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalTreeProjects() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotTreeProjectsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.treeProjectRecordID(projectID: payload.projectID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalCareTasks() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotCareTasksForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.careTaskRecordID(taskID: payload.taskID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalCareSchedules() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotCareSchedulesForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.careScheduleRecordID(scheduleID: payload.scheduleID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalWorkRecords() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotWorkRecordsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.workRecordID(workID: payload.workID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalCollections() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotCollectionsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.collectionRecordID(collectionID: payload.collectionID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalPots() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotPotsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.potRecordID(potID: payload.potID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalYamadori() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotYamadoriForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.yamadoriRecordID(yamadoriID: payload.yamadoriID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalYamadoriFinds() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotYamadoriFindsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.yamadoriFindRecordID(findID: payload.findID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalSeedBatches() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotSeedBatchesForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.seedBatchRecordID(seedBatchID: payload.seedBatchID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalNurseryProjects() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotNurseryProjectsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.nurseryProjectRecordID(nurseryProjectID: payload.nurseryProjectID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalJournalEntries() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotJournalEntriesForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.journalEntryRecordID(journalEntryID: payload.journalEntryID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalBonsAIDialogs() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotBonsAIDialogsForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.bonsaiDialogRecordID(dialogID: payload.dialogID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalSoilStock() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotSoilStockForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.soilStockRecordID(soilStockID: payload.soilStockID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func enqueueAllLocalSoilMixes() async {
        guard let engine, let applier else { return }
        let payloads = await applier.snapshotSoilMixesForUpload()
        let changes: [CKSyncEngine.PendingRecordZoneChange] = payloads.map { payload in
            let id = LibraryCloudKitSchema.soilMixRecordID(soilMixID: payload.soilMixID)
            return payload.deleted ? .deleteRecord(id) : .saveRecord(id)
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    private func loadState() -> CKSyncEngine.State.Serialization? {
        guard let data = UserDefaults.standard.data(forKey: Self.stateKey) else { return nil }
        return try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: data)
    }

    private func saveState(_ state: CKSyncEngine.State.Serialization) {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.stateKey)
        }
    }

    // MARK: - Record builders

    private func makeTreeRecord(for payload: LibraryCloudTreePayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.treeRecordID(treeID: payload.treeID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.treeRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.treeRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.treeModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.treeDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.treePayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.treePayloadKey] = nil
        }
        return record
    }

    private func makeGardenRecord(for payload: LibraryCloudGardenPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.gardenRecordID(gardenID: payload.gardenID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.gardenRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.gardenRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.gardenModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.gardenDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.gardenPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.gardenPayloadKey] = nil
        }
        return record
    }

    private func makeLocationRecord(for payload: LibraryCloudLocationPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.locationRecordID(locationID: payload.locationID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.locationRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.locationRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.locationModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.locationDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.locationPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.locationPayloadKey] = nil
        }
        return record
    }

    private func makeTreeProjectRecord(for payload: LibraryCloudTreeProjectPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.treeProjectRecordID(projectID: payload.projectID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.treeProjectRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.treeProjectRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.treeProjectModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.treeProjectDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.treeProjectPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.treeProjectPayloadKey] = nil
        }
        return record
    }

    private func makeCareTaskRecord(for payload: LibraryCloudCareTaskPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.careTaskRecordID(taskID: payload.taskID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.careTaskRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.careTaskRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.careTaskModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.careTaskDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.careTaskPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.careTaskPayloadKey] = nil
        }
        return record
    }

    private func makeCareScheduleRecord(for payload: LibraryCloudCareSchedulePayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.careScheduleRecordID(scheduleID: payload.scheduleID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.careScheduleRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.careScheduleRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.careScheduleModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.careScheduleDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.careSchedulePayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.careSchedulePayloadKey] = nil
        }
        return record
    }

    private func makeWorkRecord(for payload: LibraryCloudWorkPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.workRecordID(workID: payload.workID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.workRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.workRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.workModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.workDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.workPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.workPayloadKey] = nil
        }
        return record
    }

    private func makeCollectionRecord(for payload: LibraryCloudCollectionPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.collectionRecordID(collectionID: payload.collectionID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.collectionRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.collectionRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.collectionModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.collectionDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.collectionPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.collectionPayloadKey] = nil
        }
        return record
    }

    private func collectionPayload(from record: CKRecord) -> LibraryCloudCollectionPayload? {
        guard case .collection(let collectionID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.collectionModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.collectionDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.collectionDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.collectionPayloadKey] as? Data
        return LibraryCloudCollectionPayload(
            collectionID: collectionID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeYamadoriRecord(for payload: LibraryCloudYamadoriPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.yamadoriRecordID(yamadoriID: payload.yamadoriID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.yamadoriRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.yamadoriRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.yamadoriModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.yamadoriDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.yamadoriPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.yamadoriPayloadKey] = nil
        }
        return record
    }

    private func yamadoriPayload(from record: CKRecord) -> LibraryCloudYamadoriPayload? {
        guard case .yamadori(let yamadoriID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.yamadoriModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.yamadoriDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.yamadoriDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.yamadoriPayloadKey] as? Data
        return LibraryCloudYamadoriPayload(
            yamadoriID: yamadoriID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeYamadoriFindRecord(for payload: LibraryCloudYamadoriFindPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.yamadoriFindRecordID(findID: payload.findID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.yamadoriFindRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.yamadoriFindRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.yamadoriFindModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.yamadoriFindDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.yamadoriFindPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.yamadoriFindPayloadKey] = nil
        }
        return record
    }

    private func yamadoriFindPayload(from record: CKRecord) -> LibraryCloudYamadoriFindPayload? {
        guard case .yamadoriFind(let findID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.yamadoriFindModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.yamadoriFindDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.yamadoriFindDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.yamadoriFindPayloadKey] as? Data
        return LibraryCloudYamadoriFindPayload(
            findID: findID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makePotRecord(for payload: LibraryCloudPotPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.potRecordID(potID: payload.potID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.potRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.potRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.potModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.potDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.potPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.potPayloadKey] = nil
        }
        return record
    }

    private func potPayload(from record: CKRecord) -> LibraryCloudPotPayload? {
        guard case .pot(let potID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.potModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.potDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.potDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.potPayloadKey] as? Data
        return LibraryCloudPotPayload(
            potID: potID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeSeedBatchRecord(for payload: LibraryCloudSeedBatchPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.seedBatchRecordID(seedBatchID: payload.seedBatchID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.seedBatchRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.seedBatchRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.seedBatchModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.seedBatchDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.seedBatchPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.seedBatchPayloadKey] = nil
        }
        return record
    }

    private func seedBatchPayload(from record: CKRecord) -> LibraryCloudSeedBatchPayload? {
        guard case .seedBatch(let seedBatchID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.seedBatchModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.seedBatchDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.seedBatchDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.seedBatchPayloadKey] as? Data
        return LibraryCloudSeedBatchPayload(
            seedBatchID: seedBatchID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeNurseryProjectRecord(for payload: LibraryCloudNurseryProjectPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.nurseryProjectRecordID(nurseryProjectID: payload.nurseryProjectID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.nurseryProjectRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.nurseryProjectRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.nurseryProjectModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.nurseryProjectDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.nurseryProjectPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.nurseryProjectPayloadKey] = nil
        }
        return record
    }

    private func nurseryProjectPayload(from record: CKRecord) -> LibraryCloudNurseryProjectPayload? {
        guard case .nurseryProject(let nurseryProjectID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.nurseryProjectModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.nurseryProjectDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.nurseryProjectDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.nurseryProjectPayloadKey] as? Data
        return LibraryCloudNurseryProjectPayload(
            nurseryProjectID: nurseryProjectID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeJournalEntryRecord(for payload: LibraryCloudJournalEntryPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.journalEntryRecordID(journalEntryID: payload.journalEntryID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.journalEntryRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.journalEntryRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.journalEntryModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.journalEntryDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.journalEntryPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.journalEntryPayloadKey] = nil
        }
        return record
    }

    private func journalEntryPayload(from record: CKRecord) -> LibraryCloudJournalEntryPayload? {
        guard case .journalEntry(let journalEntryID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.journalEntryModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.journalEntryDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.journalEntryDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.journalEntryPayloadKey] as? Data
        return LibraryCloudJournalEntryPayload(
            journalEntryID: journalEntryID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeBonsAIDialogRecord(for payload: LibraryCloudBonsAIDialogPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.bonsaiDialogRecordID(dialogID: payload.dialogID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.bonsaiDialogRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.bonsaiDialogRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.bonsaiDialogModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.bonsaiDialogDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.bonsaiDialogPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.bonsaiDialogPayloadKey] = nil
        }
        return record
    }

    private func bonsaiDialogPayload(from record: CKRecord) -> LibraryCloudBonsAIDialogPayload? {
        guard case .bonsaiDialog(let dialogID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.bonsaiDialogModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.bonsaiDialogDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.bonsaiDialogDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.bonsaiDialogPayloadKey] as? Data
        return LibraryCloudBonsAIDialogPayload(
            dialogID: dialogID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeSoilStockRecord(for payload: LibraryCloudSoilStockPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.soilStockRecordID(soilStockID: payload.soilStockID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.soilStockRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.soilStockRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.soilStockModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.soilStockDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.soilStockPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.soilStockPayloadKey] = nil
        }
        return record
    }

    private func soilStockPayload(from record: CKRecord) -> LibraryCloudSoilStockPayload? {
        guard case .soilStock(let soilStockID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.soilStockModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.soilStockDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.soilStockDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.soilStockPayloadKey] as? Data
        return LibraryCloudSoilStockPayload(
            soilStockID: soilStockID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeSoilMixRecord(for payload: LibraryCloudSoilMixPayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.soilMixRecordID(soilMixID: payload.soilMixID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.soilMixRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.soilMixRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.soilMixModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.soilMixDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.soilMixPayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.soilMixPayloadKey] = nil
        }
        return record
    }

    private func soilMixPayload(from record: CKRecord) -> LibraryCloudSoilMixPayload? {
        guard case .soilMix(let soilMixID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.soilMixModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.soilMixDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.soilMixDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.soilMixPayloadKey] as? Data
        return LibraryCloudSoilMixPayload(
            soilMixID: soilMixID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func gardenPayload(from record: CKRecord) -> LibraryCloudGardenPayload? {
        guard case .garden(let gardenID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.gardenModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.gardenDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.gardenDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.gardenPayloadKey] as? Data
        return LibraryCloudGardenPayload(
            gardenID: gardenID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func locationPayload(from record: CKRecord) -> LibraryCloudLocationPayload? {
        guard case .location(let locationID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.locationModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.locationDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.locationDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.locationPayloadKey] as? Data
        return LibraryCloudLocationPayload(
            locationID: locationID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func treeProjectPayload(from record: CKRecord) -> LibraryCloudTreeProjectPayload? {
        guard case .treeProject(let projectID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.treeProjectModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.treeProjectDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.treeProjectDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.treeProjectPayloadKey] as? Data
        return LibraryCloudTreeProjectPayload(
            projectID: projectID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func careTaskPayload(from record: CKRecord) -> LibraryCloudCareTaskPayload? {
        guard case .careTask(let taskID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.careTaskModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.careTaskDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.careTaskDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.careTaskPayloadKey] as? Data
        return LibraryCloudCareTaskPayload(
            taskID: taskID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func careSchedulePayload(from record: CKRecord) -> LibraryCloudCareSchedulePayload? {
        guard case .careSchedule(let scheduleID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.careScheduleModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.careScheduleDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.careScheduleDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.careSchedulePayloadKey] as? Data
        return LibraryCloudCareSchedulePayload(
            scheduleID: scheduleID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func workPayload(from record: CKRecord) -> LibraryCloudWorkPayload? {
        guard case .work(let workID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.workModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.workDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.workDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.workPayloadKey] as? Data
        return LibraryCloudWorkPayload(
            workID: workID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private func makeImageRecord(for payload: LibraryCloudImagePayload) -> CKRecord {
        let recordID = LibraryCloudKitSchema.imageRecordID(imageID: payload.imageID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.imageRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.imageRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.imageModifiedAtKey] = payload.modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.imageDeletedKey] = (payload.deleted ? 1 : 0) as CKRecordValue
        if let jsonData = payload.jsonData {
            record[LibraryCloudKitSchema.imagePayloadKey] = jsonData as CKRecordValue
        } else {
            record[LibraryCloudKitSchema.imagePayloadKey] = nil
        }
        if let jpeg = payload.thumbnailJPEG, !jpeg.isEmpty {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("bw-thumb-\(payload.imageID.uuidString).jpg")
            try? jpeg.write(to: url, options: .atomic)
            record[LibraryCloudKitSchema.imageThumbnailKey] = CKAsset(fileURL: url)
        }
        return record
    }

    private func makePreviewRecord(imageID: UUID, modifiedAt: Date, jpeg: Data) -> CKRecord {
        let recordID = LibraryCloudKitSchema.imagePreviewRecordID(imageID: imageID)
        let record = systemFields.record(
            recordType: LibraryCloudKitSchema.imagePreviewRecordType,
            recordID: recordID
        ) ?? CKRecord(
            recordType: LibraryCloudKitSchema.imagePreviewRecordType,
            recordID: recordID
        )
        record[LibraryCloudKitSchema.imagePreviewModifiedAtKey] = modifiedAt as CKRecordValue
        record[LibraryCloudKitSchema.imagePreviewDeletedKey] = 0 as CKRecordValue
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("bw-preview-\(imageID.uuidString).jpg")
        try? jpeg.write(to: url, options: .atomic)
        record[LibraryCloudKitSchema.imagePreviewAssetKey] = CKAsset(fileURL: url)
        return record
    }

    private func treePayload(from record: CKRecord) -> LibraryCloudTreePayload? {
        guard case .tree(let treeID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.treeModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.treeDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.treeDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.treePayloadKey] as? Data
        return LibraryCloudTreePayload(
            treeID: treeID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data
        )
    }

    private nonisolated static func readAssetData(_ asset: CKAsset?) -> Data? {
        guard let url = asset?.fileURL else { return nil }
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        return try? handle.readToEnd()
    }

    private nonisolated static func imagePayload(from record: CKRecord) -> LibraryCloudImagePayload? {
        guard case .image(let imageID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.imageModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.imageDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.imageDeletedKey] as? Int) ?? 0) != 0
        let data = record[LibraryCloudKitSchema.imagePayloadKey] as? Data
        let thumb = readAssetData(record[LibraryCloudKitSchema.imageThumbnailKey] as? CKAsset)
        return LibraryCloudImagePayload(
            imageID: imageID,
            modifiedAt: modified,
            deleted: deleted,
            jsonData: data,
            thumbnailJPEG: thumb
        )
    }

    private nonisolated static func previewPayload(from record: CKRecord) -> LibraryCloudPreviewPayload? {
        guard case .imagePreview(let imageID) = LibraryCloudKitSchema.kind(
            for: record.recordType,
            recordName: record.recordID.recordName
        ) else { return nil }
        let modified = record[LibraryCloudKitSchema.imagePreviewModifiedAtKey] as? Date ?? .distantPast
        let deleted = ((record[LibraryCloudKitSchema.imagePreviewDeletedKey] as? Int64) ?? 0) != 0
            || ((record[LibraryCloudKitSchema.imagePreviewDeletedKey] as? Int) ?? 0) != 0
        let jpeg = readAssetData(record[LibraryCloudKitSchema.imagePreviewAssetKey] as? CKAsset)
        return LibraryCloudPreviewPayload(
            imageID: imageID,
            modifiedAt: modified,
            deleted: deleted,
            previewJPEG: jpeg
        )
    }

    @MainActor
    private func handleSentRecordZoneChanges(_ event: CKSyncEngine.Event.SentRecordZoneChanges) async {
        for record in event.savedRecords {
            systemFields.save(record: record)
        }
        for recordID in event.deletedRecordIDs {
            systemFields.remove(recordName: recordID.recordName)
        }

        var treesToApply: [LibraryCloudTreePayload] = []
        var gardensToApply: [LibraryCloudGardenPayload] = []
        var locationsToApply: [LibraryCloudLocationPayload] = []
        var treeProjectsToApply: [LibraryCloudTreeProjectPayload] = []
        var careTasksToApply: [LibraryCloudCareTaskPayload] = []
        var careSchedulesToApply: [LibraryCloudCareSchedulePayload] = []
        var workToApply: [LibraryCloudWorkPayload] = []
        var collectionsToApply: [LibraryCloudCollectionPayload] = []
        var potsToApply: [LibraryCloudPotPayload] = []
        var yamadoriToApply: [LibraryCloudYamadoriPayload] = []
        var findsToApply: [LibraryCloudYamadoriFindPayload] = []
        var seedsToApply: [LibraryCloudSeedBatchPayload] = []
        var nurseryToApply: [LibraryCloudNurseryProjectPayload] = []
        var journalToApply: [LibraryCloudJournalEntryPayload] = []
        var bonsaiDialogsToApply: [LibraryCloudBonsAIDialogPayload] = []
        var soilStockToApply: [LibraryCloudSoilStockPayload] = []
        var soilMixToApply: [LibraryCloudSoilMixPayload] = []

        for failure in event.failedRecordSaves {
            let error = failure.error
            let name = failure.record.recordID.recordName
            let detail = "\(name): \(error.localizedDescription)"
            if lastUnderlyingRecordFailure == nil {
                lastUnderlyingRecordFailure = detail
            }
            if error.code == .serverRecordChanged, let server = error.serverRecord {
                systemFields.save(record: server)
                let localStamp = Self.recordModifiedAt(failure.record)
                let serverStamp = Self.recordModifiedAt(server)
                // Local newer → keep push intent with the server change tag.
                // Server newer/equal → adopt server into the local catalog; do not requeue.
                if localStamp > serverStamp {
                    engine?.state.add(pendingRecordZoneChanges: [.saveRecord(failure.record.recordID)])
                    Self.logger.info(
                        "serverRecordChanged for \(name, privacy: .public) — local newer, requeued"
                    )
                } else {
                    switch LibraryCloudKitSchema.kind(
                        for: server.recordType,
                        recordName: server.recordID.recordName
                    ) {
                    case .tree:
                        if let payload = treePayload(from: server) { treesToApply.append(payload) }
                    case .garden:
                        if let payload = gardenPayload(from: server) { gardensToApply.append(payload) }
                    case .location:
                        if let payload = locationPayload(from: server) { locationsToApply.append(payload) }
                    case .treeProject:
                        if let payload = treeProjectPayload(from: server) {
                            treeProjectsToApply.append(payload)
                        }
                    case .careTask:
                        if let payload = careTaskPayload(from: server) { careTasksToApply.append(payload) }
                    case .careSchedule:
                        if let payload = careSchedulePayload(from: server) {
                            careSchedulesToApply.append(payload)
                        }
                    case .work:
                        if let payload = workPayload(from: server) { workToApply.append(payload) }
                    case .collection:
                        if let payload = collectionPayload(from: server) {
                            collectionsToApply.append(payload)
                        }
                    case .pot:
                        if let payload = potPayload(from: server) { potsToApply.append(payload) }
                    case .yamadori:
                        if let payload = yamadoriPayload(from: server) { yamadoriToApply.append(payload) }
                    case .yamadoriFind:
                        if let payload = yamadoriFindPayload(from: server) {
                            findsToApply.append(payload)
                        }
                    case .seedBatch:
                        if let payload = seedBatchPayload(from: server) { seedsToApply.append(payload) }
                    case .nurseryProject:
                        if let payload = nurseryProjectPayload(from: server) {
                            nurseryToApply.append(payload)
                        }
                    case .journalEntry:
                        if let payload = journalEntryPayload(from: server) {
                            journalToApply.append(payload)
                        }
                    case .bonsaiDialog:
                        if let payload = bonsaiDialogPayload(from: server) {
                            bonsaiDialogsToApply.append(payload)
                        }
                    case .soilStock:
                        if let payload = soilStockPayload(from: server) {
                            soilStockToApply.append(payload)
                        }
                    case .soilMix:
                        if let payload = soilMixPayload(from: server) { soilMixToApply.append(payload) }
                    case .image, .imagePreview, .none:
                        break
                    }
                    Self.logger.info(
                        "serverRecordChanged for \(name, privacy: .public) — adopted server (no requeue)"
                    )
                }
            } else if error.code == .zoneNotFound {
                engine?.state.add(pendingDatabaseChanges: [
                    .saveZone(CKRecordZone(zoneID: LibraryCloudKitSchema.zoneID))
                ])
                engine?.state.add(pendingRecordZoneChanges: [.saveRecord(failure.record.recordID)])
            } else if error.code == .unknownItem {
                // Stale local change tag (record gone on server) — create fresh on next send.
                systemFields.remove(recordName: name)
                engine?.state.add(pendingRecordZoneChanges: [.saveRecord(failure.record.recordID)])
                Self.logger.info(
                    "unknownItem for \(name, privacy: .public) — cleared system fields and requeued"
                )
            } else {
                Self.logger.error(
                    "Record save failed \(name, privacy: .public): \(error.localizedDescription, privacy: .public)"
                )
            }
        }

        guard let applier else { return }
        if !treesToApply.isEmpty { await applier.applyRemoteTreePayloads(treesToApply) }
        if !collectionsToApply.isEmpty { await applier.applyRemoteCollectionPayloads(collectionsToApply) }
        if !potsToApply.isEmpty { await applier.applyRemotePotPayloads(potsToApply) }
        if !gardensToApply.isEmpty { await applier.applyRemoteGardenPayloads(gardensToApply) }
        if !locationsToApply.isEmpty { await applier.applyRemoteLocationPayloads(locationsToApply) }
        if !treeProjectsToApply.isEmpty {
            await applier.applyRemoteTreeProjectPayloads(treeProjectsToApply)
        }
        if !yamadoriToApply.isEmpty { await applier.applyRemoteYamadoriPayloads(yamadoriToApply) }
        if !findsToApply.isEmpty { await applier.applyRemoteYamadoriFindPayloads(findsToApply) }
        if !seedsToApply.isEmpty { await applier.applyRemoteSeedBatchPayloads(seedsToApply) }
        if !nurseryToApply.isEmpty { await applier.applyRemoteNurseryProjectPayloads(nurseryToApply) }
        if !journalToApply.isEmpty { await applier.applyRemoteJournalEntryPayloads(journalToApply) }
        if !bonsaiDialogsToApply.isEmpty { await applier.applyRemoteBonsAIDialogPayloads(bonsaiDialogsToApply) }
        if !soilStockToApply.isEmpty { await applier.applyRemoteSoilStockPayloads(soilStockToApply) }
        if !soilMixToApply.isEmpty { await applier.applyRemoteSoilMixPayloads(soilMixToApply) }
        if !workToApply.isEmpty { await applier.applyRemoteWorkPayloads(workToApply) }
        if !careTasksToApply.isEmpty { await applier.applyRemoteCareTaskPayloads(careTasksToApply) }
        if !careSchedulesToApply.isEmpty {
            await applier.applyRemoteCareSchedulePayloads(careSchedulesToApply)
        }
    }

    private nonisolated static func recordModifiedAt(_ record: CKRecord) -> Date {
        (record["modifiedAt"] as? Date) ?? .distantPast
    }

    private func selectBatchChanges(
        from pending: [CKSyncEngine.PendingRecordZoneChange]
    ) -> [CKSyncEngine.PendingRecordZoneChange] {
        var selected: [CKSyncEngine.PendingRecordZoneChange] = []
        var assetSaves = 0
        var jsonSaves = 0
        selected.reserveCapacity(min(pending.count, 40))
        for change in pending {
            switch change {
            case .saveRecord(let recordID):
                let kind = LibraryCloudKitSchema.kind(forRecordName: recordID.recordName)
                switch kind {
                case .image, .imagePreview:
                    if assetSaves >= Self.maxImageAssetSavesPerBatch { continue }
                    assetSaves += 1
                    selected.append(change)
                case .tree, .garden, .location, .treeProject, .careTask, .careSchedule, .work, .collection, .pot,
                     .yamadori, .yamadoriFind, .seedBatch, .nurseryProject, .journalEntry, .bonsaiDialog, .soilStock, .soilMix, .none:
                    if jsonSaves >= Self.maxJSONRecordSavesPerBatch { continue }
                    jsonSaves += 1
                    selected.append(change)
                }
            case .deleteRecord:
                selected.append(change)
            @unknown default:
                selected.append(change)
            }
        }
        return selected
    }
}

extension LibraryCloudSyncEngine: CKSyncEngineDelegate {
    nonisolated func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        switch event {
        case .stateUpdate(let update):
            await MainActor.run { saveState(update.stateSerialization) }

        case .accountChange(let change):
            await MainActor.run {
                Self.logger.info("Account change: \(String(describing: change), privacy: .public)")
            }

        case .fetchedDatabaseChanges(let changes):
            await MainActor.run {
                Self.logger.debug("Fetched database changes: \(changes.modifications.count) mods")
            }

        case .fetchedRecordZoneChanges(let changes):
            // Read CKAsset bytes off the main actor before applying.
            var trees: [LibraryCloudTreePayload] = []
            var images: [LibraryCloudImagePayload] = []
            var previews: [LibraryCloudPreviewPayload] = []
            var gardens: [LibraryCloudGardenPayload] = []
            var locations: [LibraryCloudLocationPayload] = []
            var treeProjects: [LibraryCloudTreeProjectPayload] = []
            var careTasks: [LibraryCloudCareTaskPayload] = []
            var careSchedules: [LibraryCloudCareSchedulePayload] = []
            var workRecords: [LibraryCloudWorkPayload] = []
            var collections: [LibraryCloudCollectionPayload] = []
            var pots: [LibraryCloudPotPayload] = []
            var yamadoriTrips: [LibraryCloudYamadoriPayload] = []
            var yamadoriFinds: [LibraryCloudYamadoriFindPayload] = []
            var seedBatches: [LibraryCloudSeedBatchPayload] = []
            var nurseryProjects: [LibraryCloudNurseryProjectPayload] = []
            var journalEntries: [LibraryCloudJournalEntryPayload] = []
            var bonsaiDialogs: [LibraryCloudBonsAIDialogPayload] = []
            var soilStockItems: [LibraryCloudSoilStockPayload] = []
            var soilMixes: [LibraryCloudSoilMixPayload] = []
            for modification in changes.modifications {
                let record = modification.record
                switch LibraryCloudKitSchema.kind(
                    for: record.recordType,
                    recordName: record.recordID.recordName
                ) {
                case .tree:
                    if let payload = await MainActor.run(body: { self.treePayload(from: record) }) {
                        trees.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .garden:
                    if let payload = await MainActor.run(body: { self.gardenPayload(from: record) }) {
                        gardens.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .location:
                    if let payload = await MainActor.run(body: { self.locationPayload(from: record) }) {
                        locations.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .treeProject:
                    if let payload = await MainActor.run(body: { self.treeProjectPayload(from: record) }) {
                        treeProjects.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .careTask:
                    if let payload = await MainActor.run(body: { self.careTaskPayload(from: record) }) {
                        careTasks.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .careSchedule:
                    if let payload = await MainActor.run(body: { self.careSchedulePayload(from: record) }) {
                        careSchedules.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .work:
                    if let payload = await MainActor.run(body: { self.workPayload(from: record) }) {
                        workRecords.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .collection:
                    if let payload = await MainActor.run(body: { self.collectionPayload(from: record) }) {
                        collections.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .pot:
                    if let payload = await MainActor.run(body: { self.potPayload(from: record) }) {
                        pots.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .yamadori:
                    if let payload = await MainActor.run(body: { self.yamadoriPayload(from: record) }) {
                        yamadoriTrips.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .yamadoriFind:
                    if let payload = await MainActor.run(body: { self.yamadoriFindPayload(from: record) }) {
                        yamadoriFinds.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .seedBatch:
                    if let payload = await MainActor.run(body: { self.seedBatchPayload(from: record) }) {
                        seedBatches.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .nurseryProject:
                    if let payload = await MainActor.run(body: { self.nurseryProjectPayload(from: record) }) {
                        nurseryProjects.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .journalEntry:
                    if let payload = await MainActor.run(body: { self.journalEntryPayload(from: record) }) {
                        journalEntries.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .bonsaiDialog:
                    if let payload = await MainActor.run(body: { self.bonsaiDialogPayload(from: record) }) {
                        bonsaiDialogs.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .soilStock:
                    if let payload = await MainActor.run(body: { self.soilStockPayload(from: record) }) {
                        soilStockItems.append(payload)
                    }
                case .soilMix:
                    if let payload = await MainActor.run(body: { self.soilMixPayload(from: record) }) {
                        soilMixes.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .image:
                    if let payload = Self.imagePayload(from: record) {
                        images.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .imagePreview:
                    if let payload = Self.previewPayload(from: record) {
                        previews.append(payload)
                    }
                    await MainActor.run { self.systemFields.save(record: record) }
                case .none:
                    break
                }
            }
            for deletion in changes.deletions {
                let recordType = deletion.recordType
                let name = deletion.recordID.recordName
                switch LibraryCloudKitSchema.kind(for: recordType, recordName: name) {
                case .tree(let id):
                    trees.append(
                        LibraryCloudTreePayload(treeID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .garden(let id):
                    gardens.append(
                        LibraryCloudGardenPayload(gardenID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .location(let id):
                    locations.append(
                        LibraryCloudLocationPayload(locationID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .treeProject(let id):
                    treeProjects.append(
                        LibraryCloudTreeProjectPayload(
                            projectID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .careTask(let id):
                    careTasks.append(
                        LibraryCloudCareTaskPayload(taskID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .careSchedule(let id):
                    careSchedules.append(
                        LibraryCloudCareSchedulePayload(
                            scheduleID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .work(let id):
                    workRecords.append(
                        LibraryCloudWorkPayload(workID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .collection(let id):
                    collections.append(
                        LibraryCloudCollectionPayload(
                            collectionID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .pot(let id):
                    pots.append(
                        LibraryCloudPotPayload(potID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .yamadori(let id):
                    yamadoriTrips.append(
                        LibraryCloudYamadoriPayload(yamadoriID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .yamadoriFind(let id):
                    yamadoriFinds.append(
                        LibraryCloudYamadoriFindPayload(findID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .seedBatch(let id):
                    seedBatches.append(
                        LibraryCloudSeedBatchPayload(seedBatchID: id, modifiedAt: .now, deleted: true, jsonData: nil)
                    )
                case .nurseryProject(let id):
                    nurseryProjects.append(
                        LibraryCloudNurseryProjectPayload(
                            nurseryProjectID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .journalEntry(let id):
                    journalEntries.append(
                        LibraryCloudJournalEntryPayload(
                            journalEntryID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .bonsaiDialog(let id):
                    bonsaiDialogs.append(
                        LibraryCloudBonsAIDialogPayload(
                            dialogID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .soilStock(let id):
                    soilStockItems.append(
                        LibraryCloudSoilStockPayload(
                            soilStockID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .soilMix(let id):
                    soilMixes.append(
                        LibraryCloudSoilMixPayload(
                            soilMixID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil
                        )
                    )
                case .image(let id):
                    images.append(
                        LibraryCloudImagePayload(
                            imageID: id,
                            modifiedAt: .now,
                            deleted: true,
                            jsonData: nil,
                            thumbnailJPEG: nil
                        )
                    )
                case .imagePreview(let id):
                    previews.append(
                        LibraryCloudPreviewPayload(
                            imageID: id,
                            modifiedAt: .now,
                            deleted: true,
                            previewJPEG: nil
                        )
                    )
                case .none:
                    break
                }
                await MainActor.run { self.systemFields.remove(recordName: name) }
            }
            if !trees.isEmpty || !images.isEmpty || !previews.isEmpty
                || !gardens.isEmpty || !locations.isEmpty || !treeProjects.isEmpty
                || !careTasks.isEmpty || !careSchedules.isEmpty || !workRecords.isEmpty
                || !collections.isEmpty || !pots.isEmpty
                || !yamadoriTrips.isEmpty || !yamadoriFinds.isEmpty
                || !seedBatches.isEmpty || !nurseryProjects.isEmpty
                || !journalEntries.isEmpty || !bonsaiDialogs.isEmpty || !soilStockItems.isEmpty || !soilMixes.isEmpty {
                await MainActor.run {
                    Task { @MainActor [weak self] in
                        guard let self, let applier = self.applier else { return }
                        if !trees.isEmpty { await applier.applyRemoteTreePayloads(trees) }
                        // After Trees so new members resolve on first render.
                        if !collections.isEmpty { await applier.applyRemoteCollectionPayloads(collections) }
                        if !pots.isEmpty { await applier.applyRemotePotPayloads(pots) }
                        if !gardens.isEmpty { await applier.applyRemoteGardenPayloads(gardens) }
                        if !locations.isEmpty { await applier.applyRemoteLocationPayloads(locations) }
                        if !treeProjects.isEmpty {
                            await applier.applyRemoteTreeProjectPayloads(treeProjects)
                        }
                        // Trips before Finds so each Find's parent trip is already local.
                        if !yamadoriTrips.isEmpty { await applier.applyRemoteYamadoriPayloads(yamadoriTrips) }
                        if !yamadoriFinds.isEmpty { await applier.applyRemoteYamadoriFindPayloads(yamadoriFinds) }
                        if !seedBatches.isEmpty { await applier.applyRemoteSeedBatchPayloads(seedBatches) }
                        if !nurseryProjects.isEmpty {
                            await applier.applyRemoteNurseryProjectPayloads(nurseryProjects)
                        }
                        if !journalEntries.isEmpty {
                            await applier.applyRemoteJournalEntryPayloads(journalEntries)
                        }
                        if !bonsaiDialogs.isEmpty {
                            await applier.applyRemoteBonsAIDialogPayloads(bonsaiDialogs)
                        }
                        if !soilStockItems.isEmpty {
                            await applier.applyRemoteSoilStockPayloads(soilStockItems)
                        }
                        if !soilMixes.isEmpty {
                            await applier.applyRemoteSoilMixPayloads(soilMixes)
                        }
                        // Work before Tasks so a completed Task's resulting Work is already local.
                        if !workRecords.isEmpty { await applier.applyRemoteWorkPayloads(workRecords) }
                        if !careTasks.isEmpty { await applier.applyRemoteCareTaskPayloads(careTasks) }
                        if !careSchedules.isEmpty {
                            await applier.applyRemoteCareSchedulePayloads(careSchedules)
                        }
                        if !images.isEmpty { await applier.applyRemoteImagePayloads(images) }
                        if !previews.isEmpty { await applier.applyRemotePreviewPayloads(previews) }
                    }
                }
            }

        case .sentRecordZoneChanges(let event):
            await handleSentRecordZoneChanges(event)

        case .sentDatabaseChanges, .willFetchChanges,
             .willFetchRecordZoneChanges, .didFetchRecordZoneChanges, .didFetchChanges,
             .willSendChanges, .didSendChanges:
            break
        @unknown default:
            break
        }
    }

    nonisolated func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let pending = await MainActor.run { () -> [CKSyncEngine.PendingRecordZoneChange] in
            let all = syncEngine.state.pendingRecordZoneChanges.filter { context.options.scope.contains($0) }
            return self.selectBatchChanges(from: all)
        }
        guard !pending.isEmpty else { return nil }

        let treeSnapshots = await applier?.snapshotTreesForUpload() ?? []
        let treesByID = Dictionary(uniqueKeysWithValues: treeSnapshots.map { ($0.treeID, $0) })
        let gardenSnapshots = await applier?.snapshotGardensForUpload() ?? []
        let gardensByID = Dictionary(gardenSnapshots.map { ($0.gardenID, $0) }, uniquingKeysWith: { first, _ in first })
        let locationSnapshots = await applier?.snapshotLocationsForUpload() ?? []
        let locationsByID = Dictionary(locationSnapshots.map { ($0.locationID, $0) }, uniquingKeysWith: { first, _ in first })
        let treeProjectSnapshots = await applier?.snapshotTreeProjectsForUpload() ?? []
        let treeProjectsByID = Dictionary(
            treeProjectSnapshots.map { ($0.projectID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let careTaskSnapshots = await applier?.snapshotCareTasksForUpload() ?? []
        let careTasksByID = Dictionary(
            careTaskSnapshots.map { ($0.taskID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let careScheduleSnapshots = await applier?.snapshotCareSchedulesForUpload() ?? []
        let careSchedulesByID = Dictionary(
            careScheduleSnapshots.map { ($0.scheduleID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let workSnapshots = await applier?.snapshotWorkRecordsForUpload() ?? []
        let workByID = Dictionary(
            workSnapshots.map { ($0.workID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let collectionSnapshots = await applier?.snapshotCollectionsForUpload() ?? []
        let collectionsByID = Dictionary(
            collectionSnapshots.map { ($0.collectionID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let potSnapshots = await applier?.snapshotPotsForUpload() ?? []
        let potsByID = Dictionary(
            potSnapshots.map { ($0.potID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let yamadoriSnapshots = await applier?.snapshotYamadoriForUpload() ?? []
        let yamadoriByID = Dictionary(
            yamadoriSnapshots.map { ($0.yamadoriID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let yamadoriFindSnapshots = await applier?.snapshotYamadoriFindsForUpload() ?? []
        let yamadoriFindsByID = Dictionary(
            yamadoriFindSnapshots.map { ($0.findID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let seedBatchSnapshots = await applier?.snapshotSeedBatchesForUpload() ?? []
        let seedBatchesByID = Dictionary(
            seedBatchSnapshots.map { ($0.seedBatchID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let nurseryProjectSnapshots = await applier?.snapshotNurseryProjectsForUpload() ?? []
        let nurseryProjectsByID = Dictionary(
            nurseryProjectSnapshots.map { ($0.nurseryProjectID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let journalEntrySnapshots = await applier?.snapshotJournalEntriesForUpload() ?? []
        let journalEntriesByID = Dictionary(
            journalEntrySnapshots.map { ($0.journalEntryID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let bonsaiDialogSnapshots = await applier?.snapshotBonsAIDialogsForUpload() ?? []
        let bonsaiDialogsByID = Dictionary(
            bonsaiDialogSnapshots.map { ($0.dialogID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let soilStockSnapshots = await applier?.snapshotSoilStockForUpload() ?? []
        let soilStockByID = Dictionary(
            soilStockSnapshots.map { ($0.soilStockID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let soilMixSnapshots = await applier?.snapshotSoilMixesForUpload() ?? []
        let soilMixByID = Dictionary(
            soilMixSnapshots.map { ($0.soilMixID, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { recordID in
            let kind = LibraryCloudKitSchema.kind(forRecordName: recordID.recordName)
            switch kind {
            case .tree(let treeID):
                // Missing snapshot: defer (do not cancel) so encode races retry; deletes use deleteRecord.
                guard let payload = treesByID[treeID], !payload.deleted else {
                    Self.logger.error("Deferring BWTree save — no payload for \(treeID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeTreeRecord(for: payload)
                }

            case .garden(let gardenID):
                guard let payload = gardensByID[gardenID], !payload.deleted else {
                    Self.logger.error("Deferring BWGarden save — no payload for \(gardenID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeGardenRecord(for: payload)
                }

            case .location(let locationID):
                guard let payload = locationsByID[locationID], !payload.deleted else {
                    Self.logger.error("Deferring BWLocation save — no payload for \(locationID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeLocationRecord(for: payload)
                }

            case .treeProject(let projectID):
                guard let payload = treeProjectsByID[projectID], !payload.deleted else {
                    Self.logger.error("Deferring BWTreeProject save — no payload for \(projectID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeTreeProjectRecord(for: payload)
                }

            case .careTask(let taskID):
                guard let payload = careTasksByID[taskID], !payload.deleted else {
                    Self.logger.error("Deferring BWCareTask save — no payload for \(taskID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeCareTaskRecord(for: payload)
                }

            case .careSchedule(let scheduleID):
                guard let payload = careSchedulesByID[scheduleID], !payload.deleted else {
                    Self.logger.error("Deferring BWCareSchedule save — no payload for \(scheduleID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeCareScheduleRecord(for: payload)
                }

            case .work(let workID):
                guard let payload = workByID[workID], !payload.deleted else {
                    Self.logger.error("Deferring BWWork save — no payload for \(workID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeWorkRecord(for: payload)
                }

            case .collection(let collectionID):
                guard let payload = collectionsByID[collectionID], !payload.deleted else {
                    Self.logger.error("Deferring BWCollection save — no payload for \(collectionID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeCollectionRecord(for: payload)
                }

            case .pot(let potID):
                guard let payload = potsByID[potID], !payload.deleted else {
                    Self.logger.error(
                        "Deferring BWPot save — no upload payload for \(potID.uuidString, privacy: .public)"
                    )
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makePotRecord(for: payload)
                }

            case .yamadori(let yamadoriID):
                guard let payload = yamadoriByID[yamadoriID], !payload.deleted else {
                    Self.logger.error("Deferring BWYamadori save — no payload for \(yamadoriID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeYamadoriRecord(for: payload)
                }

            case .yamadoriFind(let findID):
                guard let payload = yamadoriFindsByID[findID], !payload.deleted else {
                    Self.logger.error("Deferring BWYamadoriFind save — no payload for \(findID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeYamadoriFindRecord(for: payload)
                }

            case .seedBatch(let seedBatchID):
                guard let payload = seedBatchesByID[seedBatchID], !payload.deleted else {
                    Self.logger.error("Deferring BWSeedBatch save — no payload for \(seedBatchID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeSeedBatchRecord(for: payload)
                }

            case .nurseryProject(let nurseryProjectID):
                guard let payload = nurseryProjectsByID[nurseryProjectID], !payload.deleted else {
                    Self.logger.error("Deferring BWNurseryProject save — no payload for \(nurseryProjectID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeNurseryProjectRecord(for: payload)
                }

            case .journalEntry(let journalEntryID):
                guard let payload = journalEntriesByID[journalEntryID], !payload.deleted else {
                    Self.logger.error("Deferring BWJournalEntry save — no payload for \(journalEntryID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeJournalEntryRecord(for: payload)
                }

            case .bonsaiDialog(let dialogID):
                guard let payload = bonsaiDialogsByID[dialogID], !payload.deleted else {
                    Self.logger.error("Deferring BWBonsAIDialog save — no payload for \(dialogID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeBonsAIDialogRecord(for: payload)
                }

            case .soilStock(let soilStockID):
                guard let payload = soilStockByID[soilStockID], !payload.deleted else {
                    Self.logger.error("Deferring BWSoilStock save — no payload for \(soilStockID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeSoilStockRecord(for: payload)
                }

            case .soilMix(let soilMixID):
                guard let payload = soilMixByID[soilMixID], !payload.deleted else {
                    Self.logger.error("Deferring BWSoilMix save — no payload for \(soilMixID.uuidString, privacy: .public)")
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeSoilMixRecord(for: payload)
                }

            case .image(let imageID):
                guard let payload = await self.applier?.imagePayloadForUpload(imageID: imageID),
                      !payload.deleted,
                      payload.thumbnailJPEG != nil || payload.jsonData != nil
                else {
                    syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                    return nil
                }
                return await MainActor.run { [weak self] in
                    self?.makeImageRecord(for: payload)
                }

            case .imagePreview(let imageID):
                guard let jpeg = await self.applier?.previewJPEGForUpload(imageID: imageID),
                      !jpeg.isEmpty
                else {
                    syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                    return nil
                }
                let modified = await self.applier?.imagePayloadForUpload(imageID: imageID)?.modifiedAt ?? .now
                return await MainActor.run { [weak self] in
                    self?.makePreviewRecord(imageID: imageID, modifiedAt: modified, jpeg: jpeg)
                }

            case .none:
                syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
                return nil
            }
        }
    }
}
