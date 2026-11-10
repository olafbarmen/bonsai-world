//
//  TreeDeleteUndo.swift
//  Bonsai World
//
//  U1 — Edit → Undo / Cmd+Z after Delete Tree. Restores the tree and the
//  links Delete Tree clears in the same action. Broader undo is tracked
//  separately (see .cursor/rules/undo-roadmap.mdc).
//

import Foundation
import Observation

/// Enough state to put a deleted tree back (same id, name, photos, memberships).
struct TreeDeleteUndoSnapshot: Sendable {
    var tree: Tree
    var collectionIDs: Set<UUID>
    var measurements: [TreeMeasurementRecord]
    var linkedYamadoriFindIDs: [UUID]
}

/// Retained undo target — `UndoManager` only keeps a weak reference to targets.
@Observable
@MainActor
final class TreeDeleteUndoTarget {
    private weak var treeService: TreeService?
    private weak var potService: PotService?
    private weak var taskService: TaskService?
    private weak var yamadoriService: YamadoriService?
    private weak var measurementHistory: TreeMeasurementHistoryStore?
    private weak var appState: AppState?

    func attach(
        treeService: TreeService,
        potService: PotService,
        taskService: TaskService,
        yamadoriService: YamadoriService,
        measurementHistory: TreeMeasurementHistoryStore,
        appState: AppState
    ) {
        self.treeService = treeService
        self.potService = potService
        self.taskService = taskService
        self.yamadoriService = yamadoriService
        self.measurementHistory = measurementHistory
        self.appState = appState
    }

    func captureSnapshot(treeID: UUID) -> TreeDeleteUndoSnapshot? {
        guard let treeService,
              let tree = treeService.getTree(id: treeID)
        else { return nil }

        let collectionIDs = Set(
            treeService.collections
                .filter { $0.treeIDs.contains(treeID) }
                .map(\.id)
        )
        let measurements = measurementHistory?.records(for: treeID) ?? []
        let linkedFinds = yamadoriService?.finds
            .filter { $0.linkedTreeID == treeID }
            .map(\.id) ?? []

        return TreeDeleteUndoSnapshot(
            tree: tree,
            collectionIDs: collectionIDs,
            measurements: measurements,
            linkedYamadoriFindIDs: linkedFinds
        )
    }

    /// Same side effects as Tree Detail → Delete Tree (before catalog remove).
    func unlinkDependencies(treeID: UUID) {
        try? potService?.unassignCurrentPot(fromTreeID: treeID)
        taskService?.unlinkDeletedTree(treeID)
        yamadoriService?.clearLinkedTreeReference(treeID: treeID)
        measurementHistory?.removeAll(for: treeID)
    }

    func restore(_ snapshot: TreeDeleteUndoSnapshot, undoManager: UndoManager?) {
        guard let treeService else { return }
        do {
            _ = try treeService.createTree(
                snapshot.tree,
                joiningCollectionIDs: snapshot.collectionIDs
            )

            if let potID = snapshot.tree.currentPotID {
                try? potService?.assignPot(potID, toTreeID: snapshot.tree.id)
            }

            for findID in snapshot.linkedYamadoriFindIDs {
                yamadoriService?.relinkTree(findID: findID, treeID: snapshot.tree.id)
            }

            for record in snapshot.measurements {
                measurementHistory?.append(record)
            }

            appState?.selectedTreeID = snapshot.tree.id

            undoManager?.registerUndo(withTarget: self) { target in
                target.redoDelete(snapshot, undoManager: undoManager)
            }
            undoManager?.setActionName("Delete Tree")
        } catch {
            print("Bonsai World: could not undo Delete Tree — \(error.localizedDescription)")
        }
    }

    /// Redo after Undo — delete again using the restored snapshot.
    func redoDelete(_ snapshot: TreeDeleteUndoSnapshot, undoManager: UndoManager?) {
        let id = snapshot.tree.id
        unlinkDependencies(treeID: id)
        do {
            try treeService?.deleteTree(id: id)
            if appState?.selectedTreeID == id {
                appState?.selectedTreeID = nil
            }
            undoManager?.registerUndo(withTarget: self) { target in
                target.restore(snapshot, undoManager: undoManager)
            }
            undoManager?.setActionName("Delete Tree")
        } catch {
            print("Bonsai World: could not redo Delete Tree — \(error.localizedDescription)")
        }
    }
}
