//
//  LibraryCloudKitSchema.swift
//  BonsaiCore
//
//  P1 — CloudKit schema constants for local-first record sync.
//

import CloudKit
import Foundation

enum LibraryCloudKitSchema {
    /// Same container as Drive Documents (entitlements).
    static let containerIdentifier = BonsaiWorldICloudLibrary.containerIdentifier

    /// Private DB zone for the grower’s library records.
    static let zoneName = "BonsaiWorldLibrary"
    static var zoneID: CKRecordZone.ID {
        CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
    }

    /// One-shot CloudKit cursor reset so both devices re-fetch / re-push after a bad split.
    static let cloudSyncResyncTokenKey = "bonsai.world.cloudSync.resyncToken"
    /// Force every local pot (incl. Cascade Pot 2) to re-upload after pot-specific sync gaps.
    /// Bump when both devices must re-push once (not on every launch).
    static let cloudSyncResyncToken = "2026-12-11-launch-delta-only"

    /// iPhone P2 — when false, library materialize skips `Images/Originals` (thumbnails/previews only).
    static let keepFullOriginalsOnPhoneKey = "bonsai.world.phone.keepFullOriginals"

    /// Trial pot created on iPhone during sync proof — not part of the Mac library.
    static let obsoletePotIDs: Set<UUID> = [
        UUID(uuidString: "D3249E72-1BF4-4683-9911-19E2E1E3D1B5")!
    ]

    // MARK: - Trees (existing P1 proof — bare UUID record names)

    static let treeRecordType = "BWTree"
    static let treePayloadKey = "payload"
    static let treeModifiedAtKey = "modifiedAt"
    static let treeDeletedKey = "deleted"

    static func treeRecordID(treeID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: treeID.uuidString, zoneID: zoneID)
    }

    // MARK: - Images (thumbnail + catalog row)

    static let imageRecordType = "BWImage"
    static let imageRecordPrefix = "image."
    static let imagePayloadKey = "payload"
    static let imageModifiedAtKey = "modifiedAt"
    static let imageDeletedKey = "deleted"
    static let imageThumbnailKey = "thumbnail"

    static func imageRecordID(imageID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: imageRecordPrefix + imageID.uuidString, zoneID: zoneID)
    }

    // MARK: - Previews (separate so large assets never block thumbs)

    static let imagePreviewRecordType = "BWImagePreview"
    static let imagePreviewRecordPrefix = "preview."
    static let imagePreviewModifiedAtKey = "modifiedAt"
    static let imagePreviewDeletedKey = "deleted"
    static let imagePreviewAssetKey = "preview"

    static func imagePreviewRecordID(imageID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: imagePreviewRecordPrefix + imageID.uuidString, zoneID: zoneID)
    }

    // MARK: - Gardens (prefixed record names — trees use bare UUID)

    static let gardenRecordType = "BWGarden"
    static let gardenRecordPrefix = "garden."
    static let gardenPayloadKey = "payload"
    static let gardenModifiedAtKey = "modifiedAt"
    static let gardenDeletedKey = "deleted"

    static func gardenRecordID(gardenID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: gardenRecordPrefix + gardenID.uuidString, zoneID: zoneID)
    }

    // MARK: - Locations

    static let locationRecordType = "BWLocation"
    static let locationRecordPrefix = "location."
    static let locationPayloadKey = "payload"
    static let locationModifiedAtKey = "modifiedAt"
    static let locationDeletedKey = "deleted"

    static func locationRecordID(locationID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: locationRecordPrefix + locationID.uuidString, zoneID: zoneID)
    }

    // MARK: - Tree Projects (design / forest — prefixed; trees use bare UUID)

    static let treeProjectRecordType = "BWTreeProject"
    static let treeProjectRecordPrefix = "project."
    static let treeProjectPayloadKey = "payload"
    static let treeProjectModifiedAtKey = "modifiedAt"
    static let treeProjectDeletedKey = "deleted"

    static func treeProjectRecordID(projectID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: treeProjectRecordPrefix + projectID.uuidString, zoneID: zoneID)
    }

    // MARK: - Care Tasks

    static let careTaskRecordType = "BWCareTask"
    static let careTaskRecordPrefix = "task."
    static let careTaskPayloadKey = "payload"
    static let careTaskModifiedAtKey = "modifiedAt"
    static let careTaskDeletedKey = "deleted"

    static func careTaskRecordID(taskID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: careTaskRecordPrefix + taskID.uuidString, zoneID: zoneID)
    }

    // MARK: - Care Schedules

    static let careScheduleRecordType = "BWCareSchedule"
    static let careScheduleRecordPrefix = "schedule."
    static let careSchedulePayloadKey = "payload"
    static let careScheduleModifiedAtKey = "modifiedAt"
    static let careScheduleDeletedKey = "deleted"

    static func careScheduleRecordID(scheduleID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: careScheduleRecordPrefix + scheduleID.uuidString, zoneID: zoneID)
    }

    // MARK: - Work records

    static let workRecordType = "BWWorkRecord"
    static let workRecordPrefix = "work."
    static let workPayloadKey = "payload"
    static let workModifiedAtKey = "modifiedAt"
    static let workDeletedKey = "deleted"

    static func workRecordID(workID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: workRecordPrefix + workID.uuidString, zoneID: zoneID)
    }

    // MARK: - Collections (Manual + Favorite Trees only)

    static let collectionRecordType = "BWCollection"
    static let collectionRecordPrefix = "collection."
    static let collectionPayloadKey = "payload"
    static let collectionModifiedAtKey = "modifiedAt"
    static let collectionDeletedKey = "deleted"

    static func collectionRecordID(collectionID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: collectionRecordPrefix + collectionID.uuidString, zoneID: zoneID)
    }

    // MARK: - Pots

    static let potRecordType = "BWPot"
    static let potRecordPrefix = "pot."
    static let potPayloadKey = "payload"
    static let potModifiedAtKey = "modifiedAt"
    static let potDeletedKey = "deleted"

    static func potRecordID(potID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: potRecordPrefix + potID.uuidString, zoneID: zoneID)
    }

    // MARK: - Yamadori trips

    static let yamadoriRecordType = "BWYamadori"
    static let yamadoriRecordPrefix = "yamadori."
    static let yamadoriPayloadKey = "payload"
    static let yamadoriModifiedAtKey = "modifiedAt"
    static let yamadoriDeletedKey = "deleted"

    static func yamadoriRecordID(yamadoriID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: yamadoriRecordPrefix + yamadoriID.uuidString, zoneID: zoneID)
    }

    // MARK: - Yamadori Finds

    static let yamadoriFindRecordType = "BWYamadoriFind"
    static let yamadoriFindRecordPrefix = "find."
    static let yamadoriFindPayloadKey = "payload"
    static let yamadoriFindModifiedAtKey = "modifiedAt"
    static let yamadoriFindDeletedKey = "deleted"

    static func yamadoriFindRecordID(findID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: yamadoriFindRecordPrefix + findID.uuidString, zoneID: zoneID)
    }

    // MARK: - Seed batches

    static let seedBatchRecordType = "BWSeedBatch"
    static let seedBatchRecordPrefix = "seed."
    static let seedBatchPayloadKey = "payload"
    static let seedBatchModifiedAtKey = "modifiedAt"
    static let seedBatchDeletedKey = "deleted"

    static func seedBatchRecordID(seedBatchID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: seedBatchRecordPrefix + seedBatchID.uuidString, zoneID: zoneID)
    }

    // MARK: - Nursery propagation projects

    static let nurseryProjectRecordType = "BWNurseryProject"
    static let nurseryProjectRecordPrefix = "nursery."
    static let nurseryProjectPayloadKey = "payload"
    static let nurseryProjectModifiedAtKey = "modifiedAt"
    static let nurseryProjectDeletedKey = "deleted"

    static func nurseryProjectRecordID(nurseryProjectID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: nurseryProjectRecordPrefix + nurseryProjectID.uuidString, zoneID: zoneID)
    }


    // MARK: - BonsAI dialogs (text; Keep on both devices)

    static let bonsaiDialogRecordType = "BWBonsAIDialog"
    static let bonsaiDialogRecordPrefix = "bonsaiDialog."
    static let bonsaiDialogPayloadKey = "payload"
    static let bonsaiDialogModifiedAtKey = "modifiedAt"
    static let bonsaiDialogDeletedKey = "deleted"

    static func bonsaiDialogRecordID(dialogID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: bonsaiDialogRecordPrefix + dialogID.uuidString, zoneID: zoneID)
    }

    // MARK: - Journal entries

    static let journalEntryRecordType = "BWJournalEntry"
    static let journalEntryRecordPrefix = "journal."
    static let journalEntryPayloadKey = "payload"
    static let journalEntryModifiedAtKey = "modifiedAt"
    static let journalEntryDeletedKey = "deleted"

    static func journalEntryRecordID(journalEntryID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: journalEntryRecordPrefix + journalEntryID.uuidString, zoneID: zoneID)
    }

    // MARK: - Soil stock

    static let soilStockRecordType = "BWSoilStock"
    static let soilStockRecordPrefix = "soil."
    static let soilStockPayloadKey = "payload"
    static let soilStockModifiedAtKey = "modifiedAt"
    static let soilStockDeletedKey = "deleted"

    static func soilStockRecordID(soilStockID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: soilStockRecordPrefix + soilStockID.uuidString, zoneID: zoneID)
    }

    // MARK: - Soil mixes

    static let soilMixRecordType = "BWSoilMix"
    static let soilMixRecordPrefix = "soilmix."
    static let soilMixPayloadKey = "payload"
    static let soilMixModifiedAtKey = "modifiedAt"
    static let soilMixDeletedKey = "deleted"

    static func soilMixRecordID(soilMixID: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: soilMixRecordPrefix + soilMixID.uuidString, zoneID: zoneID)
    }

    // MARK: - Record name routing

    enum RecordKind: Sendable, Equatable {
        case tree(UUID)
        case image(UUID)
        case imagePreview(UUID)
        case garden(UUID)
        case location(UUID)
        case treeProject(UUID)
        case careTask(UUID)
        case careSchedule(UUID)
        case work(UUID)
        case collection(UUID)
        case pot(UUID)
        case yamadori(UUID)
        case yamadoriFind(UUID)
        case seedBatch(UUID)
        case nurseryProject(UUID)
        case journalEntry(UUID)
        case bonsaiDialog(UUID)
        case soilStock(UUID)
        case soilMix(UUID)
    }

    static func kind(forRecordName name: String) -> RecordKind? {
        if name.hasPrefix(imageRecordPrefix) {
            let raw = String(name.dropFirst(imageRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .image(id)
        }
        if name.hasPrefix(imagePreviewRecordPrefix) {
            let raw = String(name.dropFirst(imagePreviewRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .imagePreview(id)
        }
        if name.hasPrefix(gardenRecordPrefix) {
            let raw = String(name.dropFirst(gardenRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .garden(id)
        }
        if name.hasPrefix(locationRecordPrefix) {
            let raw = String(name.dropFirst(locationRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .location(id)
        }
        if name.hasPrefix(treeProjectRecordPrefix) {
            let raw = String(name.dropFirst(treeProjectRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .treeProject(id)
        }
        if name.hasPrefix(careTaskRecordPrefix) {
            let raw = String(name.dropFirst(careTaskRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .careTask(id)
        }
        if name.hasPrefix(careScheduleRecordPrefix) {
            let raw = String(name.dropFirst(careScheduleRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .careSchedule(id)
        }
        if name.hasPrefix(workRecordPrefix) {
            let raw = String(name.dropFirst(workRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .work(id)
        }
        if name.hasPrefix(collectionRecordPrefix) {
            let raw = String(name.dropFirst(collectionRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .collection(id)
        }
        if name.hasPrefix(potRecordPrefix) {
            let raw = String(name.dropFirst(potRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .pot(id)
        }
        if name.hasPrefix(yamadoriRecordPrefix) {
            let raw = String(name.dropFirst(yamadoriRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .yamadori(id)
        }
        if name.hasPrefix(yamadoriFindRecordPrefix) {
            let raw = String(name.dropFirst(yamadoriFindRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .yamadoriFind(id)
        }
        if name.hasPrefix(seedBatchRecordPrefix) {
            let raw = String(name.dropFirst(seedBatchRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .seedBatch(id)
        }
        if name.hasPrefix(nurseryProjectRecordPrefix) {
            let raw = String(name.dropFirst(nurseryProjectRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .nurseryProject(id)
        }
        if name.hasPrefix(journalEntryRecordPrefix) {
            let raw = String(name.dropFirst(journalEntryRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .journalEntry(id)
        }
        if name.hasPrefix(bonsaiDialogRecordPrefix) {
            let raw = String(name.dropFirst(bonsaiDialogRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .bonsaiDialog(id)
        }
        if name.hasPrefix(soilMixRecordPrefix) {
            let raw = String(name.dropFirst(soilMixRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .soilMix(id)
        }
        if name.hasPrefix(soilStockRecordPrefix) {
            let raw = String(name.dropFirst(soilStockRecordPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            return .soilStock(id)
        }
        guard let id = UUID(uuidString: name) else { return nil }
        return .tree(id)
    }

    static func kind(for recordType: CKRecord.RecordType, recordName: String) -> RecordKind? {
        switch recordType {
        case treeRecordType:
            guard let id = UUID(uuidString: recordName) else { return nil }
            return .tree(id)
        case imageRecordType:
            return kind(forRecordName: recordName)
        case imagePreviewRecordType:
            return kind(forRecordName: recordName)
        case gardenRecordType:
            return kind(forRecordName: recordName)
        case locationRecordType:
            return kind(forRecordName: recordName)
        case treeProjectRecordType:
            return kind(forRecordName: recordName)
        case careTaskRecordType:
            return kind(forRecordName: recordName)
        case careScheduleRecordType:
            return kind(forRecordName: recordName)
        case workRecordType:
            return kind(forRecordName: recordName)
        case collectionRecordType:
            return kind(forRecordName: recordName)
        case potRecordType:
            return kind(forRecordName: recordName)
        case yamadoriRecordType:
            return kind(forRecordName: recordName)
        case yamadoriFindRecordType:
            return kind(forRecordName: recordName)
        case seedBatchRecordType:
            return kind(forRecordName: recordName)
        case nurseryProjectRecordType:
            return kind(forRecordName: recordName)
        case journalEntryRecordType:
            return kind(forRecordName: recordName)
        case bonsaiDialogRecordType:
            return kind(forRecordName: recordName)
        case soilStockRecordType:
            return kind(forRecordName: recordName)
        case soilMixRecordType:
            return kind(forRecordName: recordName)
        default:
            return kind(forRecordName: recordName)
        }
    }
}
