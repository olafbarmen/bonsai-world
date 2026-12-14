//
//  TreeService.swift
//  Bonsai World
//
//  Application-facing Tree API. Views talk only to TreeService — never to
//  TreeRepository, CollectionRepository, or PreviewData.
//
//  Dependency flow:
//    Views → TreeService → TreeRepository / CollectionRepository
//
//  Botanical identity (Genus / Species / Cultivar / Botanical Name / Bonsai Name) and Tree ID
//  are immutable after create in the editor. Catalog repair may realign genus / species /
//  cultivar IDs to the stored Botanical Name when Lists order changes.
//
//  Collection membership is owned by Collection records (``Collection/treeIDs``) — not Tree.
//  Collection CRUD still lives here; ``CollectionServiceError`` already has its own file.
//  Full CollectionService extraction is planned after Mac test backup/commit.
//

import Foundation
import Observation

/// Coordinates Tree access for Features. Backed by any `TreeRepository` and `CollectionRepository`.
@Observable
@MainActor
final class TreeService {
    private let repository: any TreeRepository
    private let collectionRepository: any CollectionRepository
    private let photoIndex: TreePhotoIndexStore?
    private let bonsaiNameSequences: BonsaiNameSequenceStore?

    /// P1 CloudKit applier — set after library launch. Nil means local-only.
    weak var cloudSyncApplier: MacLibraryCloudSyncApplier?
    @ObservationIgnored private var isApplyingCloudKit = false

    /// Observable snapshot of all trees. Refreshed after every mutating call.
    private(set) var trees: [Tree]

    /// Observable snapshot of all collections. Refreshed after collection mutations.
    private(set) var collections: [Collection]

    init(
        repository: any TreeRepository,
        collectionRepository: any CollectionRepository,
        photoIndex: TreePhotoIndexStore? = nil,
        bonsaiNameSequences: BonsaiNameSequenceStore? = nil
    ) {
        self.repository = repository
        self.collectionRepository = collectionRepository
        self.photoIndex = photoIndex
        self.bonsaiNameSequences = bonsaiNameSequences
        let catalogWasRead: Bool
        if let libraryRepo = repository as? LibraryTreeRepository {
            switch libraryRepo.readTreesCatalog() {
            case .loaded:
                catalogWasRead = true
            case .missing, .unreadable:
                catalogWasRead = false
            }
        } else {
            catalogWasRead = true
        }
        var loaded = repository.getAllTrees()
        // Tree is SSOT for photos. Index may fill empty trees once (legacy), then
        // is rebuilt as a derived mirror and locked — never overwrites Trees again.
        // An unread catalog must not write the photo index, name sequences, or collections.
        if catalogWasRead, let photoIndex {
            let migratedIDs = Set(photoIndex.migrateMissingPhotosIfNeeded(into: &loaded))
            if !migratedIDs.isEmpty {
                // Patch photos on disk rows only — never replace Season via full updateTree (S3).
                if let libraryRepo = repository as? LibraryTreeRepository {
                    for tree in loaded where migratedIDs.contains(tree.id) {
                        try? libraryRepo.patchPhotoMembership(
                            treeID: tree.id,
                            primaryImageID: tree.primaryImageID,
                            imageIDs: tree.imageIDs
                        )
                    }
                } else {
                    for tree in loaded where migratedIDs.contains(tree.id) {
                        _ = try? repository.updateTree(tree)
                    }
                }
                loaded = repository.getAllTrees()
            }
            photoIndex.rebuildFromTreesAsSourceOfTruth(loaded)
        }
        if catalogWasRead, Self.migrateUnspecifiedCultivarBonsaiNames(in: &loaded, repository: repository) {
            loaded = repository.getAllTrees()
        }
        if catalogWasRead, Self.migrateDuplicatedSpeciesAbbreviationBonsaiNames(in: &loaded, repository: repository) {
            loaded = repository.getAllTrees()
        }
        self.trees = loaded
        self.collections = collectionRepository.getAllCollections()
        if catalogWasRead {
            ensureSystemSmartCollections()
            bonsaiNameSequences?.reconcile(with: self.trees)
        }
    }

    /// Rewrites legacy `GEN-SPE-XXX-YYYY-NNN` → `GEN-SPE-YYYY-NNN` and persists.
    /// Patches name on disk only so Season and other fields are not replaced (S3).
    @discardableResult
    private static func migrateUnspecifiedCultivarBonsaiNames(
        in trees: inout [Tree],
        repository: any TreeRepository
    ) -> Bool {
        var didChange = false
        let libraryRepo = repository as? LibraryTreeRepository
        for index in trees.indices {
            guard let rewritten = TreeNamingService.bonsaiNameByRemovingUnspecifiedCultivar(
                trees[index].bonsaiName
            ) else { continue }
            trees[index].bonsaiName = rewritten
            if let libraryRepo {
                try? libraryRepo.patchBonsaiName(treeID: trees[index].id, bonsaiName: rewritten)
            } else {
                _ = try? repository.updateTree(trees[index])
            }
            didChange = true
        }
        return didChange
    }

    /// Rewrites mistaken `GEN-GEN-YYYY-NNN` (from full binomial as species) using Botanical Name.
    /// Skips when the corrected name is already used by another tree.
    @discardableResult
    private static func migrateDuplicatedSpeciesAbbreviationBonsaiNames(
        in trees: inout [Tree],
        repository: any TreeRepository
    ) -> Bool {
        var didChange = false
        let libraryRepo = repository as? LibraryTreeRepository
        let usedNames = Set(
            trees.map { $0.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines) }
        )
        for index in trees.indices {
            guard let rewritten = TreeNamingService.bonsaiNameByFixingDuplicatedSpeciesAbbreviation(
                bonsaiName: trees[index].bonsaiName,
                botanicalName: trees[index].botanicalName
            ) else { continue }
            let trimmed = rewritten.trimmingCharacters(in: .whitespacesAndNewlines)
            let current = trees[index].bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed != current, !usedNames.contains(trimmed) else { continue }

            trees[index].bonsaiName = trimmed
            if let libraryRepo {
                try? libraryRepo.patchBonsaiName(treeID: trees[index].id, bonsaiName: trimmed)
            } else {
                _ = try? repository.updateTree(trees[index])
            }
            didChange = true
        }
        return didChange
    }

    /// Aligns genus / species / cultivar IDs with Botanical Name.
    /// Botanical Name and Bonsai Name stay unchanged. Safe to call on every library open.
    func repairBotanicalIdentity(genera: [Genus], species: [Species], cultivars: [Cultivar]) {
        let catalog = TreeBotanicalIdentityRepair.Catalog(
            genera: genera,
            species: species,
            cultivars: cultivars
        )
        let repaired = trees.compactMap { TreeBotanicalIdentityRepair.repaired($0, catalog: catalog) }
        guard !repaired.isEmpty else { return }

        do {
            try repository.repairBotanicalIdentities(repaired)
        } catch {
            return
        }

        trees = repository.getAllTrees()
        bonsaiNameSequences?.reconcile(with: trees)
    }

    // MARK: - Reads

    func getAllTrees() -> [Tree] {
        trees
    }

    func getTree(id: UUID) -> Tree? {
        trees.first { $0.id == id } ?? repository.getTree(id: id)
    }

    func trees(at locationID: UUID) -> [Tree] {
        trees.filter { $0.locationID == locationID }
    }

    /// Trees of a given Genus — used to resolve dynamic Task/Schedule targets
    /// (e.g. "water every Acer the same way").
    func trees(genusID: UUID) -> [Tree] {
        trees.filter { $0.genusID == genusID }
    }

    /// Trees still in the grower’s care (no disposal method).
    var treesInCare: [Tree] {
        trees.filter(\.isInCare)
    }

    /// Trees whose ownership has ended (disposal method set).
    var treesFormer: [Tree] {
        trees.filter { !$0.isInCare }
    }

    /// Trees that belong to a Collection.
    /// Lifecycle Smart Collections resolve from disposal outcome.
    /// Needs Water / Today's Work / Needs Repotting resolve from ``liveMembers``.
    /// Needs Photos is In Care trees without a photo (same as Dashboard Library).
    /// Other Smart Collections still use the stored ID list until their rules ship.
    func trees(
        inCollection collectionID: UUID,
        disposalMethods: [DisposalMethod] = [],
        liveMembers: SmartCollectionLiveMembers = SmartCollectionLiveMembers()
    ) -> [Tree] {
        if SystemSmartCollections.isNeedsWater(collectionID) {
            return trees.filter { liveMembers.needsWater.contains($0.id) }
        }
        if SystemSmartCollections.isTodaysWork(collectionID) {
            return trees.filter { liveMembers.todaysWork.contains($0.id) }
        }
        if SystemSmartCollections.isNeedsRepotting(collectionID) {
            return trees.filter { liveMembers.needsRepotting.contains($0.id) }
        }
        if SystemSmartCollections.isNeedsPhotos(collectionID) {
            return treesInCare.filter(\.lacksPhoto)
        }
        if let outcome = SystemSmartCollections.lifecycleOutcome(for: collectionID) {
            let methodIDs = Set(disposalMethods.filter { $0.outcome == outcome }.map(\.id))
            return trees.filter { tree in
                guard let id = tree.disposalMethodID else { return false }
                return methodIDs.contains(id)
            }
        }
        guard let collection = collection(id: collectionID) else { return [] }
        let memberIDs = Set(collection.treeIDs)
        return trees.filter { memberIDs.contains($0.id) }
    }

    /// Member count for a Collection (same resolution as ``trees(inCollection:disposalMethods:liveMembers:)``).
    func treeCount(
        inCollection collectionID: UUID,
        disposalMethods: [DisposalMethod] = [],
        liveMembers: SmartCollectionLiveMembers = SmartCollectionLiveMembers()
    ) -> Int {
        trees(
            inCollection: collectionID,
            disposalMethods: disposalMethods,
            liveMembers: liveMembers
        ).count
    }

    /// Smart Collections in permanent navigation order (Favorite Trees, Today's Work, …).
    /// Lifecycle outcomes (Died, Sold, …) are ``formerTreeCollections``, not this list.
    var smartCollections: [Collection] {
        collections
            .filter { collection in
                collection.isSmart
                    && SystemSmartCollections.lifecycleOutcome(for: collection.id) == nil
            }
            .sorted { lhs, rhs in
                let left = SystemSmartCollections.sortIndex(for: lhs.id) ?? Int.max
                let right = SystemSmartCollections.sortIndex(for: rhs.id) ?? Int.max
                if left != right { return left < right }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    /// Died, Sold, Gifted, Donated, Exchanged, Lost — same names as on the Trees list.
    var formerTreeCollections: [Collection] {
        collections
            .filter { collection in
                collection.isSmart
                    && SystemSmartCollections.lifecycleOutcome(for: collection.id) != nil
            }
            .sorted { lhs, rhs in
                let left = SystemSmartCollections.sortIndex(for: lhs.id) ?? Int.max
                let right = SystemSmartCollections.sortIndex(for: rhs.id) ?? Int.max
                if left != right { return left < right }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    /// User-created Manual Collections (My Collections).
    var manualCollections: [Collection] {
        collections
            .filter(\.isManual)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Default Collection when entering the module or restoring selection.
    /// Prefers last opened; otherwise the first My Collection; then Smart; then Former Trees.
    func defaultCollectionID(lastOpened: UUID?) -> UUID? {
        if let lastOpened, collection(id: lastOpened) != nil {
            return lastOpened
        }
        if let firstManual = manualCollections.first {
            return firstManual.id
        }
        if let firstSmart = smartCollections.first {
            return firstSmart.id
        }
        return formerTreeCollections.first?.id
    }

    /// Reloads trees from the repository.
    /// Never replaces a non-empty in-memory catalog with empty / unread without grower choice.
    func reload() {
        if let libraryRepo = repository as? LibraryTreeRepository {
            switch libraryRepo.readTreesCatalog() {
            case .loaded(let loaded):
                if LibraryCatalogEvidence.shouldRequireChoiceBeforeAdopting(
                    incomingCount: loaded.count,
                    baselineCount: trees.count
                ) {
                    pendingCatalogAdoption = PendingCatalogAdoption(
                        incomingTrees: loaded,
                        reason: loaded.isEmpty ? .incomingEmpty : .incomingShrink
                    )
                    print(
                        "Bonsai World: kept \(trees.count) trees — refused to adopt \(loaded.count) without choice"
                    )
                    return
                }
                trees = loaded
                pendingCatalogAdoption = nil
            case .missing:
                if trees.isEmpty {
                    trees = []
                } else {
                    print("Bonsai World: kept \(trees.count) trees; Trees.json missing on disk")
                }
            case .unreadable(let detail):
                print("Bonsai World: kept \(trees.count) trees; Trees.json unreadable: \(detail)")
            }
            return
        }
        trees = repository.getAllTrees()
    }

    /// Incoming catalog that would wipe or shrink memory — grower must choose before adopt.
    private(set) var pendingCatalogAdoption: PendingCatalogAdoption?

    struct PendingCatalogAdoption: Equatable {
        var incomingTrees: [Tree]
        var reason: LibraryCatalogChoiceReason
    }

    /// Grower confirmed adopting the pending (possibly empty) catalog.
    func confirmPendingCatalogAdoption() {
        guard let pending = pendingCatalogAdoption else { return }
        trees = pending.incomingTrees
        pendingCatalogAdoption = nil
        photoIndex?.rebuildFromTreesAsSourceOfTruth(trees)
        bonsaiNameSequences?.reconcile(with: trees)
    }

    /// Grower declined — keep memory and clear the pending adopt.
    func declinePendingCatalogAdoption() {
        pendingCatalogAdoption = nil
    }

    /// Empty Personal Library — adopt whatever is on disk now, even if empty.
    /// Skips the shrink/wipe choice that protects against accidental sync wipes.
    func adoptDiskCatalogAfterIntentionalEmpty() {
        if let libraryRepo = repository as? LibraryTreeRepository {
            switch libraryRepo.readTreesCatalog() {
            case .loaded(let loaded):
                trees = loaded
            case .missing, .unreadable:
                trees = []
            }
        } else {
            trees = repository.getAllTrees()
        }
        pendingCatalogAdoption = nil
        collections = collectionRepository.getAllCollections()
        photoIndex?.rebuildFromTreesAsSourceOfTruth(trees)
        bonsaiNameSequences?.reconcile(with: trees)
    }

    /// True when any remaining tree (In Care or Former) already has this Bonsai Name.
    func isBonsaiNameInUse(_ name: String, excluding treeID: UUID? = nil) -> Bool {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return false }
        return trees.contains { tree in
            if let treeID, tree.id == treeID { return false }
            return tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(needle) == .orderedSame
        }
    }

    /// Next Bonsai Name sequence for a species (does not consume sequence).
    func nextBonsaiNameSequence(for speciesID: UUID) -> Int {
        if let bonsaiNameSequences {
            return bonsaiNameSequences.nextSequence(forSpecies: speciesID, existingTrees: trees)
        }
        return TreeNamingService.nextSequence(
            forSpecies: speciesID,
            existingTrees: trees
        )
    }

    // MARK: - Collection support (membership owned by Collection records)

    func collection(id: UUID) -> Collection? {
        collections.first { $0.id == id } ?? collectionRepository.getCollection(id: id)
    }

    /// Collections that include the given tree — resolved from ``Collection/treeIDs``.
    func collections(for treeID: UUID) -> [Collection] {
        collections.filter { $0.treeIDs.contains(treeID) }
    }

    func isMember(treeID: UUID, collectionID: UUID) -> Bool {
        collection(id: collectionID)?.treeIDs.contains(treeID) == true
    }

    func toggleMembership(treeID: UUID, collectionID: UUID) {
        if isMember(treeID: treeID, collectionID: collectionID) {
            try? removeTree(treeID, from: collectionID)
        } else {
            try? addTree(treeID, to: collectionID)
        }
    }

    /// Adds trees to a collection by ID only. Skips existing members.
    /// Throws ``CollectionServiceError/carePolicyConflict`` when a tree already
    /// belongs to a different Care-policy Collection.
    func addTreesToCollection(treeIDs: [UUID], collectionID: UUID) throws {
        let unique = Array(Set(treeIDs))
        var added: [UUID] = []
        for treeID in unique where !isMember(treeID: treeID, collectionID: collectionID) {
            try addTree(treeID, to: collectionID)
            added.append(treeID)
        }
        if !added.isEmpty {
            let collectionName = collection(id: collectionID)?.name ?? "Collection"
            let names = added.compactMap { getTree(id: $0).map { TreePresentation.title(for: $0) } }
            LibraryActivityStore.shared.record(
                title: added.count == 1
                    ? "Added to “\(collectionName)”"
                    : "Added \(added.count) trees to “\(collectionName)”",
                detail: names.prefix(6).joined(separator: ", "),
                relatedTreeIDs: added,
                relatedNames: names
            )
        }
    }

    /// Removes a tree from one Collection only. Does not delete the Tree.
    func removeTreeFromCollection(treeID: UUID, collectionID: UUID) {
        let collectionName = collection(id: collectionID)?.name ?? "Collection"
        let treeName = getTree(id: treeID).map { TreePresentation.title(for: $0) }
        try? removeTree(treeID, from: collectionID)
        if let treeName {
            LibraryActivityStore.shared.record(
                title: "Removed from “\(collectionName)”",
                detail: treeName,
                relatedTreeIDs: [treeID],
                relatedNames: [treeName]
            )
        }
    }

    /// Sets which Collections include this tree. Collection records are the source of truth.
    /// Only Manual Collections (My Collections) — Smart Collections keep their own membership.
    func setCollectionMembership(treeID: UUID, collectionIDs: Set<UUID>) throws {
        let current = Set(collections(for: treeID).filter(\.isManual).map(\.id))
        let target = Set(collectionIDs.filter { collection(id: $0)?.isManual == true })

        for collectionID in current.subtracting(target) {
            try removeTree(treeID, from: collectionID)
        }
        for collectionID in target.subtracting(current) {
            try addTree(treeID, to: collectionID)
        }
    }

    func isFavoriteTree(_ treeID: UUID) -> Bool {
        isMember(treeID: treeID, collectionID: SystemSmartCollections.StableID.favoriteTrees)
    }

    func setFavoriteTree(_ treeID: UUID, isFavorite: Bool) {
        let collectionID = SystemSmartCollections.StableID.favoriteTrees
        if isFavorite {
            try? addTreesToCollection(treeIDs: [treeID], collectionID: collectionID)
        } else {
            removeTreeFromCollection(treeID: treeID, collectionID: collectionID)
        }
    }

    /// Sets or clears which Pot a Tree is currently using. Only ``PotService`` should
    /// call this — it owns keeping the matching ``Pot/linkedTreeID`` and status in sync.
    /// A no-op when `treeID` is unknown (the Tree may have been deleted).
    func setCurrentPotID(_ potID: UUID?, forTreeID treeID: UUID) {
        guard var tree = getTree(id: treeID) else { return }
        guard tree.currentPotID != potID else { return }
        tree.currentPotID = potID
        _ = try? updateTree(tree)
    }

    /// Creates an empty Collection (membership starts empty).
    @discardableResult
    func addCollection(
        name: String,
        description: String = "",
        color: String? = nil,
        icon: String? = nil
    ) -> Collection {
        let collection = Collection(
            name: name,
            description: description,
            type: .manual,
            color: color,
            icon: icon,
            treeIDs: []
        )
        _ = try? collectionRepository.createCollection(collection)
        refreshCollections()
        noteCollectionCloudKitChange(id: collection.id)
        return collection
    }

    /// Updates Collection metadata only. Preserves type, membership, and smart definition.
    @discardableResult
    func updateCollectionMetadata(
        id: UUID,
        name: String,
        description: String,
        color: String?,
        icon: String?
    ) throws -> Collection {
        guard var collection = collectionRepository.getCollection(id: id) else {
            throw CollectionRepositoryError.notFound(id)
        }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw CollectionServiceError.nameRequired
        }
        collection.name = trimmedName
        collection.description = description.trimmingCharacters(in: .whitespacesAndNewlines)
        collection.color = color
        collection.icon = icon
        collection.modifiedDate = .now
        let updated = try collectionRepository.updateCollection(collection)
        refreshCollections()
        noteCollectionCloudKitChange(id: updated.id)
        return updated
    }

    /// Deletes a Manual Collection. Trees stay in the library; care-policy links are cleared.
    func deleteCollection(id: UUID) throws {
        guard let collection = collectionRepository.getCollection(id: id) else {
            throw CollectionRepositoryError.notFound(id)
        }
        guard collection.isManual else {
            throw CollectionServiceError.systemCollectionLocked
        }
        clearCarePolicyCollection(id)
        try collectionRepository.deleteCollection(id: id)
        refreshCollections()
        noteCollectionCloudKitChange(id: id, deleted: true)
    }

    /// Writes a collection back after Undo, including care-policy links on its trees.
    func restoreCollection(_ restored: Collection) throws {
        var collection = restored
        collection.modifiedDate = .now
        if collectionRepository.getCollection(id: collection.id) != nil {
            _ = try collectionRepository.updateCollection(collection)
        } else {
            _ = try collectionRepository.createCollection(collection)
        }
        refreshCollections()
        noteCollectionCloudKitChange(id: collection.id)
        if collection.isCarePolicyCollection {
            try assignCarePolicyToMembers(collectionID: collection.id)
        } else {
            clearCarePolicyCollection(collection.id)
        }
    }

    /// Applies a Detail metadata draft. Membership is not part of the draft.
    func applyCollectionDetailDraft(id: UUID, draft: CollectionDetailDraft) throws {
        guard var collection = collectionRepository.getCollection(id: id) else {
            throw CollectionRepositoryError.notFound(id)
        }
        let trimmedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw CollectionServiceError.nameRequired
        }

        let wasCarePolicy = collection.isCarePolicyCollection
        let willBeCarePolicy = collection.isManual && draft.isCarePolicyCollection

        if willBeCarePolicy {
            for treeID in collection.treeIDs {
                try ensureCarePolicyAssignable(treeID: treeID, collectionID: id)
            }
        }

        collection.name = trimmedName
        collection.description = draft.collectionDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        collection.color = draft.color
        collection.icon = draft.icon
        collection.isCarePolicyCollection = willBeCarePolicy
        collection.wateringMode = draft.wateringMode
        collection.autoTimesPerDay = TreeWateringPolicyResolver.clampedTimes(draft.autoTimesPerDay)
        collection.heatWatchEnabled = draft.heatWatchEnabled
        collection.modifiedDate = .now

        let updated = try collectionRepository.updateCollection(collection)
        refreshCollections()
        noteCollectionCloudKitChange(id: updated.id)

        if updated.isCarePolicyCollection {
            try assignCarePolicyToMembers(collectionID: updated.id)
        } else if wasCarePolicy {
            clearCarePolicyCollection(updated.id)
        }
    }

    /// Effective watering policy for a tree (override → Care-policy Collection → Silent default).
    func effectiveWateringPolicy(for treeID: UUID) -> EffectiveWateringPolicy {
        guard let tree = getTree(id: treeID) else { return .default }
        return TreeWateringPolicyResolver.effective(for: tree) { collection(id: $0) }
    }

    func carePolicyCollections() -> [Collection] {
        collections.filter { $0.isManual && $0.isCarePolicyCollection }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: - Writes

    /// Validates and constructs a new Tree from an Add Tree draft, then persists it.
    ///
    /// This is the **single** place the Add Tree business rules live — genus,
    /// species, and location are required; location must exist in Reference Data.
    /// Every platform's Add Tree UI calls this method rather than re-implementing
    /// validation and field mapping itself.
    /// `validLocationIDs` is supplied by the caller (Reference Data owns the catalog;
    /// TreeService does not depend on ReferenceDataService to avoid a circular dependency).
    @discardableResult
    func createTree(
        fromDraft draft: NewTreeDraft,
        validLocationIDs: Set<UUID>,
        joiningCollectionIDs: Set<UUID> = []
    ) throws -> Tree {
        guard draft.genusID != nil, draft.speciesID != nil else {
            throw TreeServiceError.genusAndSpeciesRequired
        }
        guard let locationID = draft.locationID else {
            throw TreeServiceError.locationRequired
        }
        guard validLocationIDs.contains(locationID) else {
            throw TreeServiceError.locationNotFound
        }

        let now = Date.now
        let winterID = draft.placementStrategy.offersWinterPlace ? draft.winterLocationID : nil
        var tree = Tree(
            botanicalName: draft.botanicalName,
            nickname: draft.nickname.trimmingCharacters(in: .whitespacesAndNewlines),
            bonsaiName: draft.bonsaiName,
            genusID: draft.genusID,
            speciesID: draft.speciesID,
            cultivarID: draft.cultivarID,
            styleID: draft.styleID,
            sizeClassID: draft.sizeClassID,
            treeStageID: draft.treeStageID,
            locationID: locationID,
            homeLocationID: locationID,
            winterLocationID: winterID,
            soilMixID: draft.soilMixID,
            potTypeID: draft.potTypeID,
            potColor: draft.potColor.trimmingCharacters(in: .whitespacesAndNewlines),
            lightConditionID: draft.lightConditionID,
            propagation: draft.propagation,
            acquisitionDate: draft.acquisitionDate,
            acquisitionMethodID: draft.acquisitionMethodID,
            acquisitionSourceName: draft.acquisitionSourceName.trimmingCharacters(in: .whitespacesAndNewlines),
            purchasePrice: draft.purchasePrice,
            acquisitionNotes: draft.acquisitionNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            lastRepottedDate: draft.lastRepottedDate,
            repottingIntervalYears: draft.repottingIntervalYears,
            placementStrategy: draft.placementStrategy,
            seasonPlacement: draft.seasonPlacement,
            createdDate: now,
            modifiedDate: now
        )
        tree.syncStandingLocationFromPlacement()

        return try createTree(tree, joiningCollectionIDs: joiningCollectionIDs)
    }

    @discardableResult
    func createTree(
        _ tree: Tree,
        joiningCollectionIDs: Set<UUID> = [],
        syncOrigin: LibrarySyncOrigin = .local
    ) throws -> Tree {
        if syncOrigin == .local {
            guard tree.genusID != nil, tree.speciesID != nil else {
                throw TreeServiceError.genusAndSpeciesRequired
            }
            let trimmedName = tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else {
                throw TreeServiceError.bonsaiNameRequired
            }
            if isBonsaiNameInUse(trimmedName, excluding: tree.id) {
                throw TreeServiceError.bonsaiNameAlreadyUsed
            }
            var tree = tree
            tree.bonsaiName = trimmedName
            let created = try repository.createTree(tree)
            photoIndex?.saveBinding(
                treeID: created.id,
                primaryImageID: created.primaryImageID,
                imageIDs: created.imageIDs
            )
            bonsaiNameSequences?.noteTree(created)
            if !joiningCollectionIDs.isEmpty {
                try setCollectionMembership(treeID: created.id, collectionIDs: joiningCollectionIDs)
            }
            reload()
            refreshCollections()
            cloudSyncApplier?.noteLocalTreeSaved(id: created.id)
            if syncOrigin == .local {
                LibraryActivityStore.shared.record(
                    title: "Added tree “\(TreePresentation.title(for: created))”",
                    relatedTreeIDs: [created.id],
                    relatedNames: [TreePresentation.title(for: created)]
                )
            }
            return created
        }

        let created = try repository.createTree(tree)
        photoIndex?.saveBinding(
            treeID: created.id,
            primaryImageID: created.primaryImageID,
            imageIDs: created.imageIDs
        )
        bonsaiNameSequences?.noteTree(created)
        reload()
        refreshCollections()
        return created
    }

    /// CloudKit batch merge — one catalog write, preserves remote `modifiedDate`.
    func applyCloudKitTreeBatch(upserts: [Tree], deleteIDs: [UUID]) throws {
        guard !upserts.isEmpty || !deleteIDs.isEmpty else { return }
        try repository.applyCloudKitBatch(upserts: upserts, deleteIDs: deleteIDs)
        for id in deleteIDs {
            removeTreeFromAllCollections(treeID: id, syncOrigin: .cloudKit)
            photoIndex?.removeBinding(treeID: id)
        }
        for tree in upserts {
            photoIndex?.saveBinding(
                treeID: tree.id,
                primaryImageID: tree.primaryImageID,
                imageIDs: tree.imageIDs
            )
            bonsaiNameSequences?.noteTree(tree)
        }
        reload()
        refreshCollections()
        if !deleteIDs.isEmpty {
            bonsaiNameSequences?.reconcile(with: trees)
        }
    }

    /// Updates a tree. Rejects any attempt to change Tree ID or permanent identity.
    @discardableResult
    func updateTree(_ tree: Tree, syncOrigin: LibrarySyncOrigin = .local) throws -> Tree {
        guard let existing = repository.getTree(id: tree.id) else {
            throw TreeRepositoryError.notFound(tree.id)
        }

        if tree.id != existing.id {
            throw TreeServiceError.treeIdentityLocked
        }

        let saved: Tree
        if syncOrigin == .cloudKit {
            saved = try repository.updateTree(tree)
        } else {
            if Self.permanentIdentityChanged(from: existing, to: tree) {
                throw TreeServiceError.botanicalIdentityLocked
            }

            var updated = tree
            updated.id = existing.id
            // Permanent identity — never taken from the incoming value.
            updated.genusID = existing.genusID
            updated.speciesID = existing.speciesID
            updated.cultivarID = existing.cultivarID
            updated.botanicalName = existing.botanicalName
            updated.bonsaiName = existing.bonsaiName
            updated.modifiedDate = .now

            saved = try repository.updateTree(updated)
        }
        photoIndex?.saveBinding(
            treeID: saved.id,
            primaryImageID: saved.primaryImageID,
            imageIDs: saved.imageIDs
        )
        reload()
        if syncOrigin == .local {
            cloudSyncApplier?.noteLocalTreeSaved(id: saved.id)
        }
        return saved
    }

    /// Puts a tree back exactly as snapshotted. Used by Edit → Undo.
    /// Skips the identity lock so a graduated name or nursery flag can return.
    @discardableResult
    func restoreTreeSnapshot(_ tree: Tree) throws -> Tree {
        if repository.getTree(id: tree.id) == nil {
            return try createTree(tree)
        }
        var updated = tree
        updated.modifiedDate = .now
        let saved = try repository.updateTree(updated)
        photoIndex?.saveBinding(
            treeID: saved.id,
            primaryImageID: saved.primaryImageID,
            imageIDs: saved.imageIDs
        )
        reload()
        return saved
    }

    /// Graduates a Yamadori nursery tree to My Trees — the one allowed Bonsai Name change after create.
    @discardableResult
    func graduateYamadoriTree(_ tree: Tree) throws -> Tree {
        guard let existing = repository.getTree(id: tree.id) else {
            throw TreeRepositoryError.notFound(tree.id)
        }
        guard existing.yamadoriNursery else {
            throw TreeServiceError.botanicalIdentityLocked
        }

        let trimmedName = tree.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw TreeServiceError.bonsaiNameRequired
        }
        if isBonsaiNameInUse(trimmedName, excluding: tree.id) {
            throw TreeServiceError.bonsaiNameAlreadyUsed
        }

        var updated = tree
        updated.id = existing.id
        updated.genusID = existing.genusID
        updated.speciesID = existing.speciesID
        updated.cultivarID = existing.cultivarID
        updated.botanicalName = existing.botanicalName
        updated.bonsaiName = trimmedName
        updated.yamadoriNursery = false
        updated.modifiedDate = .now

        let saved = try repository.updateTree(updated)
        photoIndex?.saveBinding(
            treeID: saved.id,
            primaryImageID: saved.primaryImageID,
            imageIDs: saved.imageIDs
        )
        bonsaiNameSequences?.noteTree(saved)
        reload()
        return saved
    }

    /// Copies botanics, placement, pot, and acquisition onto a new Tree.
    /// New id and Bonsai Name (next sequence). Photos, measurements, notes, and disposal are not copied.
    @discardableResult
    func duplicateTree(
        id: UUID,
        genusName: String,
        speciesName: String,
        cultivarName: String?
    ) throws -> Tree {
        guard let source = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }

        let year: Int = {
            if let date = source.acquisitionDate {
                return TreeNamingService.acquisitionYear(from: date)
            }
            return TreeNamingService.acquisitionYear(from: .now)
        }()
        let sequence: Int = {
            guard let speciesID = source.speciesID else { return 1 }
            return nextBonsaiNameSequence(for: speciesID)
        }()
        let bonsaiName = TreeNamingService.makeGeneratedBonsaiName(
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: cultivarName,
            botanicalName: source.botanicalName,
            existingBonsaiName: source.bonsaiName,
            acquisitionYear: year,
            sequence: sequence
        )
        guard !bonsaiName.isEmpty else {
            throw TreeServiceError.bonsaiNameRequired
        }

        let now = Date.now
        let copy = Tree(
            botanicalName: source.botanicalName,
            bonsaiName: bonsaiName,
            genusID: source.genusID,
            speciesID: source.speciesID,
            cultivarID: source.cultivarID,
            styleID: source.styleID,
            sizeClassID: source.sizeClassID,
            treeStageID: source.treeStageID,
            healthStatus: source.healthStatus,
            healthCause: source.healthCause,
            fertilizerHealth: source.fertilizerHealth,
            fertilizerKindOverride: source.fertilizerKindOverride,
            locationID: source.locationID,
            homeLocationID: source.homeLocationID,
            winterLocationID: source.winterLocationID,
            soilMixID: source.soilMixID,
            potTypeID: source.potTypeID,
            potColor: source.potColor,
            lightConditionID: source.lightConditionID,
            potLengthMillimetres: source.potLengthMillimetres,
            potWidthMillimetres: source.potWidthMillimetres,
            potHeightMillimetres: source.potHeightMillimetres,
            potDiameterMillimetres: source.potDiameterMillimetres,
            originYear: source.originYear,
            countryOfOrigin: source.countryOfOrigin,
            propagation: source.propagation,
            acquisitionDate: source.acquisitionDate,
            acquisitionMethodID: source.acquisitionMethodID,
            acquisitionSourceName: source.acquisitionSourceName,
            purchasePrice: source.purchasePrice,
            currentValue: source.currentValue,
            acquisitionNotes: source.acquisitionNotes,
            lastRepottedDate: source.lastRepottedDate,
            repottingIntervalYears: source.repottingIntervalYears,
            createdDate: now,
            modifiedDate: now
        )

        let collectionIDs = Set(collections(for: id).filter(\.isManual).map(\.id))
        return try createTree(copy, joiningCollectionIDs: collectionIDs)
    }

    /// Clears disposal so the tree is In Care again. History (work, photos, notes) stays.
    @discardableResult
    func returnToCare(id: UUID) throws -> Tree {
        guard var tree = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }
        let title = TreePresentation.title(for: tree)
        tree.disposalDate = nil
        tree.disposalMethodID = nil
        tree.disposalPartyName = ""
        tree.disposalPrice = nil
        tree.disposalNotes = ""
        let saved = try updateTree(tree)
        LibraryActivityStore.shared.record(
            title: "Returned “\(title)” to My Trees",
            relatedTreeIDs: [id],
            relatedNames: [title]
        )
        return saved
    }

    /// Removes the Tree, cleans manual Collection membership, and drops the
    /// photo-index binding. Does not delete gallery image assets, Work history,
    /// Pots, or Tasks — callers orchestrate those unlink / preserve steps.
    func deleteTree(id: UUID, syncOrigin: LibrarySyncOrigin = .local) throws {
        let title = getTree(id: id).map { TreePresentation.title(for: $0) }
        try repository.deleteTree(id: id)
        removeTreeFromAllCollections(treeID: id, syncOrigin: syncOrigin)
        photoIndex?.removeBinding(treeID: id)
        reload()
        refreshCollections()
        bonsaiNameSequences?.reconcile(with: trees)
        if syncOrigin == .local {
            cloudSyncApplier?.noteLocalTreeDeleted(id: id)
            if let title {
                LibraryActivityStore.shared.record(
                    title: "Deleted tree “\(title)”",
                    relatedTreeIDs: [id],
                    relatedNames: [title]
                )
            }
        }
    }

    // MARK: - Convenience (session UI)

    func setNickname(id: UUID, to nickname: String) throws {
        guard var tree = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }
        tree.nickname = nickname
        try updateTree(tree)
    }

    func updateVision(treeID: UUID, vision: TreeVision) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        var visionToSave = vision
        if let legacyTargetStyleID = visionToSave.targetStyleID {
            if tree.styleID == nil {
                tree.styleID = legacyTargetStyleID
            }
            visionToSave.targetStyleID = nil
        }
        tree.vision = visionToSave
        try updateTree(tree)
    }

    // MARK: - Shaping

    /// Ensures legacy Vision characteristics are migrated into Shaping areas once.
    @discardableResult
    func ensureShapingMigrated(treeID: UUID) throws -> TreeShaping {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        var shaping = tree.shaping ?? TreeShaping.empty
        guard !shaping.didMigrateVision else {
            return shaping
        }
        if let vision = tree.vision {
            var migratedVision = vision
            migratedVision.migrateLegacyCharacteristicsIfNeeded()
            if migratedVision.hasContent {
                shaping.migrateFromVision(migratedVision)
            }
            var slimVision = migratedVision
            slimVision.prepareForSave()
            tree.vision = slimVision
        }
        shaping.didMigrateVision = true
        tree.shaping = shaping
        try updateTree(tree)
        return shaping
    }

    func shaping(for treeID: UUID) -> TreeShaping {
        (try? ensureShapingMigrated(treeID: treeID)) ?? .empty
    }

    func updateShaping(treeID: UUID, shaping: TreeShaping) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        tree.shaping = shaping
        try updateTree(tree)
    }

    func updateShapingArea(treeID: UUID, area: ShapingAreaID, record: ShapingAreaRecord) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        var shaping = tree.shaping ?? TreeShaping.empty
        shaping.setRecord(record, for: area)
        tree.shaping = shaping
        try updateTree(tree)
    }

    @discardableResult
    func appendShapingHistory(
        treeID: UUID,
        area: ShapingAreaID,
        entry: ShapingHistoryEntry
    ) throws -> ShapingHistoryEntry {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        var shaping = tree.shaping ?? TreeShaping.empty
        var record = shaping.record(for: area)
        record.history.append(entry)
        shaping.setRecord(record, for: area)
        tree.shaping = shaping
        try updateTree(tree)
        return entry
    }

    func linkShapingHistoryWorkRecord(
        treeID: UUID,
        area: ShapingAreaID,
        historyEntryID: UUID,
        workRecordID: UUID
    ) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        var shaping = tree.shaping ?? TreeShaping.empty
        var record = shaping.record(for: area)
        guard let index = record.history.firstIndex(where: { $0.id == historyEntryID }) else { return }
        record.history[index].linkedWorkRecordID = workRecordID
        shaping.setRecord(record, for: area)
        tree.shaping = shaping
        try updateTree(tree)
    }

    /// Image IDs used as Vision or Shaping reference images — never tree gallery / Primary.
    func referenceImageIDs(for tree: Tree) -> Set<UUID> {
        var ids = Set(tree.vision?.referenceImageIDs ?? [])
        if let shaping = tree.shaping {
            for record in shaping.areas.values {
                ids.formUnion(record.referenceImageIDs)
            }
        }
        return ids
    }

    func referenceImageIDs() -> Set<UUID> {
        Set(trees.flatMap { Array(referenceImageIDs(for: $0)) })
    }

    func isReferenceImage(_ imageID: UUID) -> Bool {
        referenceImageIDs().contains(imageID)
    }

    func setPrimaryImage(treeID: UUID, imageID: UUID) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        // Exclusive shaping/vision references stay out of Primary; gallery-owned sketches may.
        if isReferenceImage(imageID), !tree.imageIDs.contains(imageID) { return }
        tree.primaryImageID = imageID
        if !tree.imageIDs.contains(imageID) {
            tree.imageIDs.insert(imageID, at: 0)
        }
        try updateTree(tree)
    }

    /// Removes a photo from the tree gallery (does not delete catalog bytes).
    func removeImage(treeID: UUID, imageID: UUID) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        let title = TreePresentation.title(for: tree)
        tree.imageIDs.removeAll { $0 == imageID }
        if tree.primaryImageID == imageID {
            tree.primaryImageID = tree.imageIDs.first
        }
        try updateTree(tree)
        LibraryActivityStore.shared.record(
            title: "Removed photo from “\(title)”",
            relatedTreeIDs: [treeID],
            relatedNames: [title]
        )
    }

    /// Removes gallery membership and any Vision / Shaping reference links for one image.
    func detachImageEverywhere(treeID: UUID, imageID: UUID) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        tree.imageIDs.removeAll { $0 == imageID }
        if tree.primaryImageID == imageID {
            tree.primaryImageID = tree.imageIDs.first
        }
        if var vision = tree.vision {
            vision.referenceImageIDs.removeAll { $0 == imageID }
            tree.vision = vision
        }
        if var shaping = tree.shaping {
            for key in Array(shaping.areas.keys) {
                var record = shaping.areas[key] ?? .empty
                record.referenceImageIDs.removeAll { $0 == imageID }
                shaping.areas[key] = record
            }
            tree.shaping = shaping
        }
        try updateTree(tree)
    }

    /// Replaces gallery order (e.g. after Capture Date sort).
    func setImageIDs(treeID: UUID, imageIDs: [UUID]) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        tree.imageIDs = imageIDs
        if let primary = tree.primaryImageID, !imageIDs.contains(primary) {
            tree.primaryImageID = imageIDs.first
        }
        try updateTree(tree)
    }

    /// Removes gallery ids that are not in the image catalog (orphans that show as leaf placeholders).
    /// Requires a loaded, non-empty catalog — never run while Images/Catalog is still attaching
    /// (that would wipe every tree gallery).
    func pruneOrphanGalleryImages(isCatalogued: (UUID) -> Bool, catalogIsReady: Bool) {
        // CloudKit may deliver tree imageIDs before the catalog row; pruning would strip them.
        guard !LibraryCloudSyncEngine.isEnabled else { return }
        guard catalogIsReady else { return }
        for tree in trees {
            let kept = tree.imageIDs.filter(isCatalogued)
            let primaryOK = tree.primaryImageID.map(isCatalogued) ?? true
            guard kept.count != tree.imageIDs.count || !primaryOK else { continue }
            try? setImageIDs(treeID: tree.id, imageIDs: kept)
        }
    }

    /// Updates denormalized “latest” Tree measurement fields from a history record.
    /// Does not touch pot dimensions — those live on the Tree (future Pot entity) only.
    func applyLatestMeasurement(treeID: UUID, from record: TreeMeasurementRecord) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        tree.heightMillimetres = record.heightMillimetres
        tree.crownWidthMillimetres = record.crownWidthMillimetres
        tree.nebariWidthMillimetres = record.nebariWidthMillimetres
        tree.trunkDiameterMillimetres = record.trunkDiameterMillimetres
        try updateTree(tree)
    }

    /// Seeds empty measurement history from Tree fields, then aligns Tree dims
    /// to the latest history record. History is SSOT for Height / Crown / Nebari / Trunk.
    func reconcileMeasurementDimensions(using history: TreeMeasurementHistoryStore) {
        var anyChanged = false
        for tree in trees {
            _ = history.ensureMigrated(from: tree)
            guard let latest = history.latest(for: tree.id) else { continue }
            let matches =
                tree.heightMillimetres == latest.heightMillimetres
                && tree.crownWidthMillimetres == latest.crownWidthMillimetres
                && tree.nebariWidthMillimetres == latest.nebariWidthMillimetres
                && tree.trunkDiameterMillimetres == latest.trunkDiameterMillimetres
            guard !matches else { continue }
            var updated = tree
            updated.heightMillimetres = latest.heightMillimetres
            updated.crownWidthMillimetres = latest.crownWidthMillimetres
            updated.nebariWidthMillimetres = latest.nebariWidthMillimetres
            updated.trunkDiameterMillimetres = latest.trunkDiameterMillimetres
            updated.modifiedDate = .now
            _ = try? repository.updateTree(updated)
            photoIndex?.saveBinding(
                treeID: updated.id,
                primaryImageID: updated.primaryImageID,
                imageIDs: updated.imageIDs
            )
            anyChanged = true
        }
        if anyChanged {
            reload()
        }
    }

    func setNotes(id: UUID, notes: String) throws {
        guard var tree = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }
        tree.notes = notes
        try updateTree(tree)
    }

    func setHealthStatus(id: UUID, healthStatus: TreeHealthStatus) throws {
        guard var tree = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }
        let title = TreePresentation.title(for: tree)
        tree.healthStatus = healthStatus
        try updateTree(tree)
        LibraryActivityStore.shared.record(
            title: "Health → \(healthStatus.title) on “\(title)”",
            relatedTreeIDs: [id],
            relatedNames: [title]
        )
    }

    /// Permanent identity is immutable after create. Always rejects changes.
    func updateBotanical(
        id: UUID,
        genusID: UUID?,
        speciesID: UUID?,
        cultivarID: UUID?,
        botanicalName: String
    ) throws {
        guard let existing = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }
        let attempted = Tree(
            id: existing.id,
            botanicalName: botanicalName,
            nickname: existing.nickname,
            bonsaiName: existing.bonsaiName,
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: cultivarID,
            styleID: existing.styleID,
            sizeClassID: existing.sizeClassID,
            treeStageID: existing.treeStageID,
            healthStatus: existing.healthStatus,
            healthCause: existing.healthCause,
            locationID: existing.locationID,
            soilMixID: existing.soilMixID,
            potTypeID: existing.potTypeID,
            potColor: existing.potColor,
            lightConditionID: existing.lightConditionID,
            heightMillimetres: existing.heightMillimetres,
            crownWidthMillimetres: existing.crownWidthMillimetres,
            nebariWidthMillimetres: existing.nebariWidthMillimetres,
            trunkDiameterMillimetres: existing.trunkDiameterMillimetres,
            potLengthMillimetres: existing.potLengthMillimetres,
            potWidthMillimetres: existing.potWidthMillimetres,
            potHeightMillimetres: existing.potHeightMillimetres,
            potDiameterMillimetres: existing.potDiameterMillimetres,
            acquisitionDate: existing.acquisitionDate,
            acquisitionMethodID: existing.acquisitionMethodID,
            acquisitionSourceName: existing.acquisitionSourceName,
            purchasePrice: existing.purchasePrice,
            currentValue: existing.currentValue,
            acquisitionNotes: existing.acquisitionNotes,
            disposalDate: existing.disposalDate,
            disposalMethodID: existing.disposalMethodID,
            disposalPartyName: existing.disposalPartyName,
            disposalPrice: existing.disposalPrice,
            disposalNotes: existing.disposalNotes,
            notes: existing.notes,
            knownHistory: existing.knownHistory,
            vision: existing.vision,
            primaryImageID: existing.primaryImageID,
            imageIDs: existing.imageIDs,
            projectIDs: existing.projectIDs,
            journalEntryIDs: existing.journalEntryIDs,
            taskIDs: existing.taskIDs,
            createdDate: existing.createdDate,
            modifiedDate: existing.modifiedDate
        )
        if Self.permanentIdentityChanged(from: existing, to: attempted) {
            throw TreeServiceError.botanicalIdentityLocked
        }
        // No-op when values match existing identity.
    }

    /// Commits an Edit Mode draft. Permanent identity and Tree ID are never taken from the draft.
    func applyDetailDraft(id: UUID, draft: TreeDetailDraft) throws {
        guard var tree = getTree(id: id) else {
            throw TreeRepositoryError.notFound(id)
        }

        tree.nickname = draft.nickname
        tree.styleID = draft.styleID
        tree.sizeClassID = draft.sizeClassID
        tree.treeStageID = draft.treeStageID
        tree.healthStatus = draft.healthStatus
        tree.healthCause = draft.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        tree.lastRepottedDate = draft.lastRepottedDate
        tree.repottingIntervalYears = draft.repottingIntervalYears.map { max(1, min(20, $0)) }
        tree.placementStrategy = draft.placementStrategy
        tree.seasonPlacement = draft.seasonPlacement
        tree.winterCareCompletedSteps = draft.winterCareCompletedSteps
        tree.springCareCompletedSteps = draft.springCareCompletedSteps
        tree.fertilizerHealth = draft.fertilizerHealth
        tree.fertilizerKindOverride = draft.fertilizerKindOverride
        if let homeLocationID = draft.homeLocationID {
            tree.homeLocationID = homeLocationID
        }
        tree.winterLocationID = draft.winterLocationID
        tree.syncStandingLocationFromPlacement()
        tree.lightConditionID = draft.lightConditionID
        tree.soilMixID = draft.soilMixID
        tree.potTypeID = draft.potTypeID
        tree.potColor = draft.potColor.trimmingCharacters(in: .whitespacesAndNewlines)
        // Height / Crown / Nebari / Trunk are measurement history events only.
        // Edit Tree must not write them from the draft — use Add Measurement →
        // ``applyLatestMeasurement``.
        tree.potLengthMillimetres = draft.potLengthMillimetres
        tree.potWidthMillimetres = draft.potWidthMillimetres
        tree.potHeightMillimetres = draft.potHeightMillimetres
        tree.potDiameterMillimetres = draft.potDiameterMillimetres

        tree.originYear = Tree.sanitizedOriginYear(draft.originYear)
        tree.countryOfOrigin = draft.countryOfOrigin.trimmingCharacters(in: .whitespacesAndNewlines)
        tree.propagation = draft.propagation

        tree.acquisitionDate = draft.acquisitionDate
        tree.acquisitionMethodID = draft.acquisitionMethodID
        tree.acquisitionSourceName = draft.acquisitionSourceName
        tree.purchasePrice = draft.purchasePrice
        tree.currentValue = draft.currentValue
        tree.acquisitionNotes = draft.acquisitionNotes

        tree.disposalDate = draft.disposalDate
        tree.disposalMethodID = draft.disposalMethodID
        tree.disposalPartyName = draft.disposalPartyName
        tree.disposalPrice = draft.disposalPrice
        tree.disposalNotes = draft.disposalNotes

        tree.notes = draft.notes
        tree.knownHistory = draft.knownHistory
        tree.carePolicyCollectionID = draft.carePolicyCollectionID
        tree.wateringModeOverride = draft.wateringModeOverride
        tree.autoTimesPerDayOverride = draft.autoTimesPerDayOverride.map(TreeWateringPolicyResolver.clampedTimes)

        // Gallery ownership is imageIDs. Sketches may also sit on shaping referenceImageIDs.
        var gallery = draft.imageIDs
        let primaryImageID = draft.primaryImageID
        tree.primaryImageID = primaryImageID

        // Prefer explicit gallery order from the draft; ensure primary is included.
        if let primaryImageID, !gallery.contains(primaryImageID) {
            gallery.insert(primaryImageID, at: 0)
        }
        tree.imageIDs = gallery

        try updateTree(tree)
        try setCollectionMembership(treeID: id, collectionIDs: draft.collectionIDs)
    }

    // MARK: - Collection membership (private)

    /// Ensures system Smart Collection placeholders exist and stay typed as Smart.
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
                _ = try? collectionRepository.updateCollection(existing)
                changed = true
            } else {
                _ = try? collectionRepository.createCollection(placeholder)
                changed = true
            }
        }

        if changed {
            refreshCollections()
        }
    }

    private func refreshCollections() {
        collections = collectionRepository.getAllCollections()
    }

    private func addTree(_ treeID: UUID, to collectionID: UUID) throws {
        guard var collection = collectionRepository.getCollection(id: collectionID) else {
            throw CollectionRepositoryError.notFound(collectionID)
        }
        guard getTree(id: treeID) != nil else {
            throw TreeRepositoryError.notFound(treeID)
        }
        guard !collection.treeIDs.contains(treeID) else { return }

        if collection.isCarePolicyCollection {
            try ensureCarePolicyAssignable(treeID: treeID, collectionID: collectionID)
        }

        collection.treeIDs.append(treeID)
        collection.modifiedDate = .now
        _ = try collectionRepository.updateCollection(collection)
        refreshCollections()
        noteCollectionCloudKitChange(id: collectionID)

        if collection.isCarePolicyCollection {
            try setCarePolicyCollectionID(treeID: treeID, collectionID: collectionID)
        }
    }

    private func removeTree(_ treeID: UUID, from collectionID: UUID) throws {
        guard var collection = collectionRepository.getCollection(id: collectionID) else {
            throw CollectionRepositoryError.notFound(collectionID)
        }
        guard collection.treeIDs.contains(treeID) else { return }
        collection.treeIDs.removeAll { $0 == treeID }
        collection.modifiedDate = .now
        _ = try collectionRepository.updateCollection(collection)
        refreshCollections()
        noteCollectionCloudKitChange(id: collectionID)

        if let tree = getTree(id: treeID), tree.carePolicyCollectionID == collectionID {
            try setCarePolicyCollectionID(treeID: treeID, collectionID: nil)
        }
    }

    private func ensureCarePolicyAssignable(treeID: UUID, collectionID: UUID) throws {
        guard let tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        guard let existingID = tree.carePolicyCollectionID, existingID != collectionID else { return }
        guard let existing = collection(id: existingID), existing.isCarePolicyCollection else { return }
        guard existing.treeIDs.contains(treeID) else { return }
        throw CollectionServiceError.carePolicyConflict(
            treeTitle: TreePresentation.title(for: tree),
            existingCollectionName: existing.name
        )
    }

    private func assignCarePolicyToMembers(collectionID: UUID) throws {
        guard let collection = collection(id: collectionID), collection.isCarePolicyCollection else { return }
        for treeID in collection.treeIDs {
            try ensureCarePolicyAssignable(treeID: treeID, collectionID: collectionID)
            try setCarePolicyCollectionID(treeID: treeID, collectionID: collectionID)
        }
    }

    private func clearCarePolicyCollection(_ collectionID: UUID) {
        for tree in trees where tree.carePolicyCollectionID == collectionID {
            try? setCarePolicyCollectionID(treeID: tree.id, collectionID: nil)
        }
    }

    private func setCarePolicyCollectionID(treeID: UUID, collectionID: UUID?) throws {
        guard var tree = getTree(id: treeID) else {
            throw TreeRepositoryError.notFound(treeID)
        }
        guard tree.carePolicyCollectionID != collectionID else { return }
        tree.carePolicyCollectionID = collectionID
        tree.modifiedDate = .now
        _ = try repository.updateTree(tree)
        reload()
    }

    /// A CloudKit-applied tree delete cleans membership locally without restamping, so the
    /// originating device's collection record (which carries the same removal) still wins.
    private func removeTreeFromAllCollections(treeID: UUID, syncOrigin: LibrarySyncOrigin) {
        var changedIDs: [UUID] = []
        for collection in collections where collection.treeIDs.contains(treeID) {
            var updated = collection
            updated.treeIDs.removeAll { $0 == treeID }
            if syncOrigin == .local {
                updated.modifiedDate = .now
            }
            if (try? collectionRepository.updateCollection(updated)) != nil {
                changedIDs.append(updated.id)
            }
        }
        refreshCollections()
        guard syncOrigin == .local else { return }
        for id in changedIDs {
            noteCollectionCloudKitChange(id: id)
        }
    }

    private func noteCollectionCloudKitChange(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        cloudSyncApplier?.noteLocalCollection(id: id, deleted: deleted)
    }

    /// Merges Manual Collections + Favorite Trees from CloudKit (last write wins on
    /// `modifiedDate`). Does not re-enqueue. Other system Smart Collections are never
    /// touched, and system IDs are never deleted.
    func applyRemoteCollections(upserts: [Collection], deletedIDs: [UUID]) {
        isApplyingCloudKit = true
        defer { isApplyingCloudKit = false }
        for id in deletedIDs where !SystemSmartCollections.ids.contains(id) {
            guard collectionRepository.getCollection(id: id)?.isManual == true else { continue }
            try? collectionRepository.deleteCollection(id: id)
        }
        for remote in upserts where remote.syncsViaCloudKit {
            if let local = collectionRepository.getCollection(id: remote.id) {
                guard let merged = Collection.cloudKitMerge(local: local, remote: remote) else { continue }
                _ = try? collectionRepository.updateCollection(merged)
            } else {
                _ = try? collectionRepository.createCollection(remote)
            }
        }
        refreshCollections()
        ensureSystemSmartCollections()
    }

    // MARK: - Permanent identity lock

    /// True when any immutable identity field would change.
    /// Locked after create: Bonsai Name, Botanical Name, Genus, Species, Cultivar.
    static func permanentIdentityChanged(from existing: Tree, to updated: Tree) -> Bool {
        existing.genusID != updated.genusID
            || existing.speciesID != updated.speciesID
            || existing.cultivarID != updated.cultivarID
            || existing.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
                != updated.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
            || existing.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
                != updated.bonsaiName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Compatibility alias for ``permanentIdentityChanged(from:to:)``.
    static func botanicalIdentityChanged(from existing: Tree, to updated: Tree) -> Bool {
        permanentIdentityChanged(from: existing, to: updated)
    }
}

extension TreeService {
    /// Preview bootstrap — pairs preview tree and collection repositories over one catalog.
    static func preview(previewData: PreviewData) -> TreeService {
        TreeService(
            repository: PreviewTreeRepository(previewData: previewData),
            collectionRepository: PreviewCollectionRepository(previewData: previewData)
        )
    }
}
