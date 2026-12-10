//
//  LibraryUndo.swift
//  Bonsai World
//
//  Edit → Undo / Cmd+Z for tree edits, photos, Yamadori, collections,
//  pots, tasks/schedules, work, and locations (U1–U3).
//  One undo step per editing session (autosave stays inside that step).
//

import Foundation

/// Original bytes kept so Undo can put a deleted photo back.
struct LibraryDeletedPhoto: Sendable {
    var asset: ImageAsset
    var original: Data
    var presentations: [ImagePresentationMetadata]
}

struct LibraryPhotoStamp: Equatable, Sendable {
    var name: String
    var captureDate: Date
}

/// Retained undo target. `UndoManager` only keeps a weak reference.
@MainActor
final class LibraryUndoTarget {
    private weak var treeService: TreeService?
    private weak var yamadoriService: YamadoriService?
    private weak var imageService: ImageService?
    private weak var potService: PotService?
    private weak var taskService: TaskService?
    private weak var workService: WorkService?
    private weak var referenceDataManager: ReferenceDataManager?
    weak var undoManager: UndoManager?

    private var isApplying = false
    private var openTreeEdits: [UUID: TreeEditBox] = [:]
    private var openYamadoriEdits: [UUID: RecordBox<Yamadori>] = [:]
    private var openFindEdits: [UUID: RecordBox<YamadoriFind>] = [:]
    private var openCollectionEdits: [UUID: RecordBox<Collection>] = [:]
    private var openPotEdits: [UUID: RecordBox<Pot>] = [:]
    private var openCareTaskEdits: [UUID: RecordBox<CareTask>] = [:]
    private var openCareScheduleEdits: [UUID: RecordBox<CareSchedule>] = [:]
    private var openLocationEdits: [UUID: RecordBox<LocationReference>] = [:]

    func attach(
        treeService: TreeService,
        yamadoriService: YamadoriService,
        imageService: ImageService,
        potService: PotService,
        taskService: TaskService,
        workService: WorkService,
        referenceDataManager: ReferenceDataManager
    ) {
        self.treeService = treeService
        self.yamadoriService = yamadoriService
        self.imageService = imageService
        self.potService = potService
        self.taskService = taskService
        self.workService = workService
        self.referenceDataManager = referenceDataManager
    }

    // MARK: - Tree fields and photos

    func noteTreeEdit(
        beforeTree: Tree,
        afterTree: Tree,
        beforeMembership: Set<UUID>,
        afterMembership: Set<UUID>,
        photoBefore: [UUID: LibraryPhotoStamp] = [:],
        photoAfter: [UUID: LibraryPhotoStamp] = [:],
        deletedPhotos: [LibraryDeletedPhoto] = []
    ) {
        guard !isApplying else { return }
        guard let undoManager else { return }
        if treesMatch(beforeTree, afterTree),
           beforeMembership == afterMembership,
           photoBefore == photoAfter,
           deletedPhotos.isEmpty {
            return
        }

        if let box = openTreeEdits[beforeTree.id] {
            box.afterTree = afterTree
            box.afterMembership = afterMembership
            box.photoAfter.merge(photoAfter) { _, new in new }
            let known = Set(box.deletedPhotos.map(\.asset.id))
            box.deletedPhotos.append(contentsOf: deletedPhotos.filter { !known.contains($0.asset.id) })
            return
        }

        let box = TreeEditBox(
            beforeTree: beforeTree,
            afterTree: afterTree,
            beforeMembership: beforeMembership,
            afterMembership: afterMembership,
            photoBefore: photoBefore,
            photoAfter: photoAfter,
            deletedPhotos: deletedPhotos
        )
        openTreeEdits[beforeTree.id] = box
        undoManager.registerUndo(withTarget: self) { target in
            target.applyTree(box, forward: false, undoManager: undoManager)
        }
        undoManager.setActionName("Edit Tree")
    }

    /// Next edit on this tree becomes its own Undo step. The open step stays on the stack.
    func closeTreeEdit(_ treeID: UUID) {
        openTreeEdits[treeID] = nil
    }

    // MARK: - Yamadori

    func noteYamadoriEdit(before: Yamadori, after: Yamadori) {
        noteRecord(
            before: before,
            after: after,
            open: &openYamadoriEdits,
            actionName: "Edit Yamadori"
        ) { [weak self] value, manager in
            self?.applyYamadori(value, undoManager: manager, actionName: "Edit Yamadori", inverse: nil)
        }
    }

    func closeYamadoriEdit(_ id: UUID) {
        openYamadoriEdits[id] = nil
    }

    func noteFindEdit(before: YamadoriFind, after: YamadoriFind) {
        noteRecord(
            before: before,
            after: after,
            open: &openFindEdits,
            actionName: "Edit Find"
        ) { [weak self] value, manager in
            self?.applyFind(value, undoManager: manager, actionName: "Edit Find", inverse: nil)
        }
    }

    func closeFindEdit(_ id: UUID) {
        openFindEdits[id] = nil
    }

    func noteYamadoriDeleted(trip: Yamadori, finds: [YamadoriFind]) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedYamadori(trip: trip, finds: finds, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Yamadori")
    }

    func noteFindDeleted(_ find: YamadoriFind) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedFind(find, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Find")
    }

    func noteFindCreated(_ find: YamadoriFind) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.undoCreatedFind(find, undoManager: undoManager)
        }
        undoManager.setActionName("Add Find")
    }

    func noteTransfer(
        beforeFind: YamadoriFind,
        beforeTree: Tree?,
        afterFind: YamadoriFind,
        afterTree: Tree
    ) {
        guard !isApplying, let undoManager else { return }
        let box = TransferBox(
            beforeFind: beforeFind,
            beforeTree: beforeTree,
            afterFind: afterFind,
            afterTree: afterTree
        )
        undoManager.registerUndo(withTarget: self) { target in
            target.applyTransfer(box, forward: false, undoManager: undoManager)
        }
        undoManager.setActionName("Transfer to Tree")
    }

    // MARK: - Collections

    func noteCollectionEdit(before: Collection, after: Collection) {
        noteRecord(
            before: before,
            after: after,
            open: &openCollectionEdits,
            actionName: "Edit Collection"
        ) { [weak self] value, manager in
            self?.applyCollection(value, undoManager: manager, actionName: "Edit Collection", inverse: nil)
        }
    }

    func closeCollectionEdit(_ id: UUID) {
        openCollectionEdits[id] = nil
    }

    func noteCollectionDeleted(_ collection: Collection) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedCollection(collection, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Collection")
    }

    func noteTreeAddedToCollection(collectionID: UUID, treeID: UUID) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.changeMembership(
                collectionID: collectionID,
                treeID: treeID,
                add: false,
                undoManager: undoManager,
                actionName: "Edit Collection"
            )
        }
        undoManager.setActionName("Edit Collection")
    }

    func noteTreeRemovedFromCollection(collectionID: UUID, treeID: UUID) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.changeMembership(
                collectionID: collectionID,
                treeID: treeID,
                add: true,
                undoManager: undoManager,
                actionName: "Edit Collection"
            )
        }
        undoManager.setActionName("Edit Collection")
    }

    // MARK: - Pots (U3)

    func notePotEdit(before: Pot, after: Pot) {
        noteRecord(
            before: before,
            after: after,
            open: &openPotEdits,
            actionName: "Edit Pot"
        ) { [weak self] value, manager in
            self?.applyPot(value, undoManager: manager, actionName: "Edit Pot", inverse: nil)
        }
    }

    func closePotEdit(_ id: UUID) {
        openPotEdits[id] = nil
    }

    func notePotDeleted(_ pot: Pot) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedPot(pot, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Pot")
    }

    // MARK: - Tasks / Schedules (U3)

    func noteCareTaskEdit(before: CareTask, after: CareTask) {
        noteRecord(
            before: before,
            after: after,
            open: &openCareTaskEdits,
            actionName: "Edit Task"
        ) { [weak self] value, manager in
            self?.applyCareTask(value, undoManager: manager, actionName: "Edit Task", inverse: nil)
        }
    }

    func closeCareTaskEdit(_ id: UUID) {
        openCareTaskEdits[id] = nil
    }

    func noteCareTaskDeleted(_ task: CareTask) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedCareTask(task, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Task")
    }

    func noteCareScheduleEdit(before: CareSchedule, after: CareSchedule) {
        noteRecord(
            before: before,
            after: after,
            open: &openCareScheduleEdits,
            actionName: "Edit Schedule"
        ) { [weak self] value, manager in
            self?.applyCareSchedule(value, undoManager: manager, actionName: "Edit Schedule", inverse: nil)
        }
    }

    func closeCareScheduleEdit(_ id: UUID) {
        openCareScheduleEdits[id] = nil
    }

    func noteCareScheduleDeleted(_ schedule: CareSchedule) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedCareSchedule(schedule, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Schedule")
    }

    // MARK: - Work (U3)

    func noteWorkCreated(_ record: WorkRecord) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.undoCreatedWork(record, undoManager: undoManager)
        }
        undoManager.setActionName("Add Work")
    }

    // MARK: - Locations (U3)

    func noteLocationEdit(before: LocationReference, after: LocationReference) {
        noteRecord(
            before: before,
            after: after,
            open: &openLocationEdits,
            actionName: "Edit Location"
        ) { [weak self] value, manager in
            self?.applyLocation(value, undoManager: manager, actionName: "Edit Location", inverse: nil)
        }
    }

    func closeLocationEdit(_ id: UUID) {
        openLocationEdits[id] = nil
    }

    func noteLocationDeleted(_ location: LocationReference) {
        guard !isApplying, let undoManager else { return }
        undoManager.registerUndo(withTarget: self) { target in
            target.restoreDeletedLocation(location, undoManager: undoManager)
        }
        undoManager.setActionName("Delete Location")
    }

    // MARK: - Apply

    private func applyTree(_ box: TreeEditBox, forward: Bool, undoManager: UndoManager?) {
        let tree = forward ? box.afterTree : box.beforeTree
        let membership = forward ? box.afterMembership : box.beforeMembership
        let stamps = forward ? box.photoAfter : box.photoBefore
        isApplying = true
        defer { isApplying = false }

        if !forward {
            for photo in box.deletedPhotos {
                Task { @MainActor in
                    await self.imageService?.restoreDeletedPhoto(photo)
                }
            }
        }

        try? treeService?.setCollectionMembership(treeID: tree.id, collectionIDs: membership)
        _ = try? treeService?.restoreTreeSnapshot(tree)
        for (id, stamp) in stamps {
            imageService?.updatePhotoMetadata(id: id, photoName: stamp.name, captureDate: stamp.captureDate)
        }

        if forward {
            for photo in box.deletedPhotos {
                Task { @MainActor in
                    try? await self.imageService?.deletePhoto(id: photo.asset.id)
                }
            }
        }

        openTreeEdits[tree.id] = nil
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyTree(box, forward: !forward, undoManager: undoManager)
        }
        undoManager?.setActionName("Edit Tree")
    }

    private func applyYamadori(
        _ trip: Yamadori,
        undoManager: UndoManager?,
        actionName: String,
        inverse: Yamadori?
    ) {
        isApplying = true
        let current = yamadoriService?.getYamadori(id: trip.id)
        defer { isApplying = false }
        LibraryActivityStore.shared.suppressing {
            if yamadoriService?.getYamadori(id: trip.id) != nil {
                _ = try? yamadoriService?.updateYamadori(trip)
            } else {
                _ = try? yamadoriService?.createYamadori(trip)
            }
        }
        openYamadoriEdits[trip.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyYamadori(next, undoManager: undoManager, actionName: actionName, inverse: trip)
        }
        undoManager?.setActionName(actionName)
    }

    private func applyFind(
        _ find: YamadoriFind,
        undoManager: UndoManager?,
        actionName: String,
        inverse: YamadoriFind?
    ) {
        isApplying = true
        let current = yamadoriService?.getFind(id: find.id)
        defer { isApplying = false }
        LibraryActivityStore.shared.suppressing {
            if yamadoriService?.getFind(id: find.id) != nil {
                _ = try? yamadoriService?.updateFind(find)
            } else {
                _ = try? yamadoriService?.createFind(find)
            }
        }
        openFindEdits[find.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyFind(next, undoManager: undoManager, actionName: actionName, inverse: find)
        }
        undoManager?.setActionName(actionName)
    }

    private func restoreDeletedYamadori(trip: Yamadori, finds: [YamadoriFind], undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        LibraryActivityStore.shared.suppressing {
            _ = try? yamadoriService?.createYamadori(trip)
            for find in finds {
                _ = try? yamadoriService?.createFind(find)
            }
        }
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeleteYamadori(trip: trip, finds: finds, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Yamadori")
    }

    private func redoDeleteYamadori(trip: Yamadori, finds: [YamadoriFind], undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? yamadoriService?.deleteYamadori(id: trip.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedYamadori(trip: trip, finds: finds, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Yamadori")
    }

    private func restoreDeletedFind(_ find: YamadoriFind, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        LibraryActivityStore.shared.suppressing {
            _ = try? yamadoriService?.createFind(find)
        }
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeleteFind(find, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Find")
    }

    private func redoDeleteFind(_ find: YamadoriFind, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? yamadoriService?.deleteFind(id: find.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedFind(find, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Find")
    }

    private func undoCreatedFind(_ find: YamadoriFind, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? yamadoriService?.deleteFind(id: find.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedFind(find, undoManager: undoManager)
        }
        undoManager?.setActionName("Add Find")
    }

    private func applyTransfer(_ box: TransferBox, forward: Bool, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        let find = forward ? box.afterFind : box.beforeFind
        let tree = forward ? Optional(box.afterTree) : box.beforeTree
        let createdTreeID = box.beforeTree?.id == box.afterTree.id ? nil : box.afterTree.id
        LibraryActivityStore.shared.suppressing {
            if yamadoriService?.getFind(id: find.id) != nil {
                _ = try? yamadoriService?.updateFind(find)
            } else {
                _ = try? yamadoriService?.createFind(find)
            }
            if let tree {
                _ = try? treeService?.restoreTreeSnapshot(tree)
            }
            if !forward, let createdTreeID {
                try? treeService?.deleteTree(id: createdTreeID)
            }
        }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyTransfer(box, forward: !forward, undoManager: undoManager)
        }
        undoManager?.setActionName("Transfer to Tree")
    }

    private func applyCollection(
        _ collection: Collection,
        undoManager: UndoManager?,
        actionName: String,
        inverse: Collection?
    ) {
        isApplying = true
        let current = treeService?.collection(id: collection.id)
        defer { isApplying = false }
        try? treeService?.restoreCollection(collection)
        openCollectionEdits[collection.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyCollection(next, undoManager: undoManager, actionName: actionName, inverse: collection)
        }
        undoManager?.setActionName(actionName)
    }

    private func restoreDeletedCollection(_ collection: Collection, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? treeService?.restoreCollection(collection)
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeleteCollection(collection, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Collection")
    }

    private func redoDeleteCollection(_ collection: Collection, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? treeService?.deleteCollection(id: collection.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedCollection(collection, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Collection")
    }

    private func changeMembership(
        collectionID: UUID,
        treeID: UUID,
        add: Bool,
        undoManager: UndoManager?,
        actionName: String
    ) {
        isApplying = true
        defer { isApplying = false }
        if add {
            try? treeService?.addTreesToCollection(treeIDs: [treeID], collectionID: collectionID)
        } else {
            treeService?.removeTreeFromCollection(treeID: treeID, collectionID: collectionID)
        }
        undoManager?.registerUndo(withTarget: self) { target in
            target.changeMembership(
                collectionID: collectionID,
                treeID: treeID,
                add: !add,
                undoManager: undoManager,
                actionName: actionName
            )
        }
        undoManager?.setActionName(actionName)
    }

    private func applyPot(
        _ pot: Pot,
        undoManager: UndoManager?,
        actionName: String,
        inverse: Pot?
    ) {
        isApplying = true
        let current = potService?.getPot(id: pot.id)
        defer { isApplying = false }
        if potService?.getPot(id: pot.id) != nil {
            _ = try? potService?.updatePot(pot)
        } else {
            _ = try? potService?.createPot(pot)
        }
        openPotEdits[pot.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyPot(next, undoManager: undoManager, actionName: actionName, inverse: pot)
        }
        undoManager?.setActionName(actionName)
    }

    private func restoreDeletedPot(_ pot: Pot, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        _ = try? potService?.createPot(pot)
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeletePot(pot, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Pot")
    }

    private func redoDeletePot(_ pot: Pot, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? potService?.deletePot(id: pot.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedPot(pot, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Pot")
    }

    private func applyCareTask(
        _ task: CareTask,
        undoManager: UndoManager?,
        actionName: String,
        inverse: CareTask?
    ) {
        isApplying = true
        let current = taskService?.tasks.first(where: { $0.id == task.id })
        defer { isApplying = false }
        _ = try? taskService?.restoreTaskSnapshot(task)
        openCareTaskEdits[task.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyCareTask(next, undoManager: undoManager, actionName: actionName, inverse: task)
        }
        undoManager?.setActionName(actionName)
    }

    private func restoreDeletedCareTask(_ task: CareTask, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        _ = try? taskService?.restoreTaskSnapshot(task)
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeleteCareTask(task, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Task")
    }

    private func redoDeleteCareTask(_ task: CareTask, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? taskService?.deleteTask(id: task.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedCareTask(task, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Task")
    }

    private func applyCareSchedule(
        _ schedule: CareSchedule,
        undoManager: UndoManager?,
        actionName: String,
        inverse: CareSchedule?
    ) {
        isApplying = true
        let current = taskService?.schedules.first(where: { $0.id == schedule.id })
        defer { isApplying = false }
        _ = try? taskService?.restoreScheduleSnapshot(schedule)
        openCareScheduleEdits[schedule.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyCareSchedule(next, undoManager: undoManager, actionName: actionName, inverse: schedule)
        }
        undoManager?.setActionName(actionName)
    }

    private func restoreDeletedCareSchedule(_ schedule: CareSchedule, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        _ = try? taskService?.restoreScheduleSnapshot(schedule)
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeleteCareSchedule(schedule, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Schedule")
    }

    private func redoDeleteCareSchedule(_ schedule: CareSchedule, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? taskService?.deleteSchedule(id: schedule.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedCareSchedule(schedule, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Schedule")
    }

    private func undoCreatedWork(_ record: WorkRecord, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        try? workService?.deleteWork(id: record.id)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreCreatedWork(record, undoManager: undoManager)
        }
        undoManager?.setActionName("Add Work")
    }

    private func restoreCreatedWork(_ record: WorkRecord, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        _ = try? workService?.importWorkRecord(record)
        undoManager?.registerUndo(withTarget: self) { target in
            target.undoCreatedWork(record, undoManager: undoManager)
        }
        undoManager?.setActionName("Add Work")
    }

    private func applyLocation(
        _ location: LocationReference,
        undoManager: UndoManager?,
        actionName: String,
        inverse: LocationReference?
    ) {
        isApplying = true
        let current = referenceDataManager?.location(id: location.id)
        defer { isApplying = false }
        referenceDataManager?.restoreLocation(location)
        openLocationEdits[location.id] = nil
        let next = inverse ?? current
        guard let next else { return }
        undoManager?.registerUndo(withTarget: self) { target in
            target.applyLocation(next, undoManager: undoManager, actionName: actionName, inverse: location)
        }
        undoManager?.setActionName(actionName)
    }

    private func restoreDeletedLocation(_ location: LocationReference, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        referenceDataManager?.restoreLocation(location)
        undoManager?.registerUndo(withTarget: self) { target in
            target.redoDeleteLocation(location, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Location")
    }

    private func redoDeleteLocation(_ location: LocationReference, undoManager: UndoManager?) {
        isApplying = true
        defer { isApplying = false }
        referenceDataManager?.delete(location.id, in: .locations)
        undoManager?.registerUndo(withTarget: self) { target in
            target.restoreDeletedLocation(location, undoManager: undoManager)
        }
        undoManager?.setActionName("Delete Location")
    }

    private func noteRecord<Value: Identifiable>(
        before: Value,
        after: Value,
        open: inout [UUID: RecordBox<Value>],
        actionName: String,
        applyFirst: @escaping (Value, UndoManager?) -> Void
    ) where Value.ID == UUID {
        guard !isApplying, let undoManager else { return }
        if let box = open[before.id] {
            box.after = after
            return
        }
        let box = RecordBox(before: before, after: after)
        open[before.id] = box
        undoManager.registerUndo(withTarget: self) { target in
            target.isApplying = true
            applyFirst(box.before, undoManager)
            target.isApplying = false
        }
        undoManager.setActionName(actionName)
    }

    private func treesMatch(_ lhs: Tree, _ rhs: Tree) -> Bool {
        var left = lhs
        var right = rhs
        left.modifiedDate = .distantPast
        right.modifiedDate = .distantPast
        return left == right
    }
}

private final class TreeEditBox {
    var beforeTree: Tree
    var afterTree: Tree
    var beforeMembership: Set<UUID>
    var afterMembership: Set<UUID>
    var photoBefore: [UUID: LibraryPhotoStamp]
    var photoAfter: [UUID: LibraryPhotoStamp]
    var deletedPhotos: [LibraryDeletedPhoto]

    init(
        beforeTree: Tree,
        afterTree: Tree,
        beforeMembership: Set<UUID>,
        afterMembership: Set<UUID>,
        photoBefore: [UUID: LibraryPhotoStamp],
        photoAfter: [UUID: LibraryPhotoStamp],
        deletedPhotos: [LibraryDeletedPhoto]
    ) {
        self.beforeTree = beforeTree
        self.afterTree = afterTree
        self.beforeMembership = beforeMembership
        self.afterMembership = afterMembership
        self.photoBefore = photoBefore
        self.photoAfter = photoAfter
        self.deletedPhotos = deletedPhotos
    }
}

private final class TransferBox {
    var beforeFind: YamadoriFind
    var beforeTree: Tree?
    var afterFind: YamadoriFind
    var afterTree: Tree

    init(beforeFind: YamadoriFind, beforeTree: Tree?, afterFind: YamadoriFind, afterTree: Tree) {
        self.beforeFind = beforeFind
        self.beforeTree = beforeTree
        self.afterFind = afterFind
        self.afterTree = afterTree
    }
}

private final class RecordBox<Value> {
    var before: Value
    var after: Value

    init(before: Value, after: Value) {
        self.before = before
        self.after = after
    }
}
