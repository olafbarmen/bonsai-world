//
//  DisplayTableService.swift
//  Bonsai World
//
//  Application-facing Tables API. Tree link is stored on DisplayTable.linkedTreeID
//  only in v1 (no Tree.currentDisplayTableID yet).
//

import Foundation
import Observation

@Observable
@MainActor
final class DisplayTableService {
    private let repository: any DisplayTableRepository
    private let treeService: TreeService

    private(set) var tables: [DisplayTable]

    init(repository: any DisplayTableRepository, treeService: TreeService) {
        self.repository = repository
        self.treeService = treeService
        self.tables = repository.getAllDisplayTables()
    }

    private func reload() {
        tables = repository.getAllDisplayTables()
    }

    func getDisplayTable(id: UUID) -> DisplayTable? {
        tables.first { $0.id == id }
    }

    var availableTables: [DisplayTable] {
        tables.filter { $0.role == .display && $0.status == .available }
    }

    @discardableResult
    func createTable(fromDraft draft: NewDisplayTableDraft) throws -> DisplayTable {
        let now = Date.now
        var history: [DisplayTableHistoryEntry] = [.init(kind: .created, date: now)]
        if let purchaseDate = draft.purchaseDate {
            history.append(.init(kind: .purchased, date: purchaseDate, note: draft.purchaseSellerName))
        }
        let isWork = draft.role == .work
        let table = DisplayTable(
            role: draft.role,
            name: draft.name.trimmingCharacters(in: .whitespacesAndNewlines),
            tableType: isWork ? "" : draft.tableType.trimmingCharacters(in: .whitespacesAndNewlines),
            maker: draft.maker.trimmingCharacters(in: .whitespacesAndNewlines),
            countryOrigin: draft.countryOrigin.trimmingCharacters(in: .whitespacesAndNewlines),
            madeYear: draft.madeYear,
            lengthMillimetres: draft.lengthMillimetres,
            widthMillimetres: draft.widthMillimetres,
            heightMillimetres: draft.heightMillimetres,
            color: draft.color.trimmingCharacters(in: .whitespacesAndNewlines),
            woodSpecies: isWork ? "" : draft.woodSpecies.trimmingCharacters(in: .whitespacesAndNewlines),
            finish: isWork ? "" : draft.finish.trimmingCharacters(in: .whitespacesAndNewlines),
            shape: draft.shape.trimmingCharacters(in: .whitespacesAndNewlines),
            condition: draft.condition.trimmingCharacters(in: .whitespacesAndNewlines),
            weightGrams: isWork ? nil : draft.weightGrams,
            workKind: draft.workKind,
            capacityKilograms: isWork ? draft.capacityKilograms : nil,
            heightAdjustable: isWork ? draft.heightAdjustable : false,
            minHeightMillimetres: isWork && draft.heightAdjustable ? draft.minHeightMillimetres : nil,
            maxHeightMillimetres: isWork && draft.heightAdjustable ? draft.maxHeightMillimetres : nil,
            purchaseDate: draft.purchaseDate,
            purchasePrice: draft.purchasePrice,
            currentValue: draft.currentValue ?? draft.purchasePrice,
            purchaseSellerName: draft.purchaseSellerName.trimmingCharacters(in: .whitespacesAndNewlines),
            purchaseNotes: draft.purchaseNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            history: history,
            createdDate: now,
            modifiedDate: now
        )
        return try createTable(table)
    }

    @discardableResult
    func createTable(_ table: DisplayTable) throws -> DisplayTable {
        let created = try repository.createDisplayTable(table)
        reload()
        return created
    }

    @discardableResult
    func updateTable(_ table: DisplayTable) throws -> DisplayTable {
        guard let existing = repository.getDisplayTable(id: table.id) else {
            throw DisplayTableRepositoryError.notFound(table.id)
        }
        guard table.id == existing.id else {
            throw DisplayTableServiceError.identityLocked
        }
        var updated = table
        updated.modifiedDate = .now
        let saved = try repository.updateDisplayTable(updated)
        reload()
        return saved
    }

    func applyDetailDraft(id: UUID, draft: DisplayTableDetailDraft) throws {
        guard var table = getDisplayTable(id: id) else {
            throw DisplayTableRepositoryError.notFound(id)
        }
        let previousRole = table.role
        let isWork = draft.role == .work
        table.role = draft.role
        table.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        table.tableType = isWork ? "" : draft.tableType.trimmingCharacters(in: .whitespacesAndNewlines)
        table.maker = draft.maker.trimmingCharacters(in: .whitespacesAndNewlines)
        table.countryOrigin = draft.countryOrigin.trimmingCharacters(in: .whitespacesAndNewlines)
        table.madeYear = draft.madeYear
        table.lengthMillimetres = draft.lengthMillimetres
        table.widthMillimetres = draft.widthMillimetres
        table.heightMillimetres = draft.heightMillimetres
        table.color = draft.color.trimmingCharacters(in: .whitespacesAndNewlines)
        table.woodSpecies = isWork ? "" : draft.woodSpecies.trimmingCharacters(in: .whitespacesAndNewlines)
        table.finish = isWork ? "" : draft.finish.trimmingCharacters(in: .whitespacesAndNewlines)
        table.shape = draft.shape.trimmingCharacters(in: .whitespacesAndNewlines)
        table.condition = draft.condition.trimmingCharacters(in: .whitespacesAndNewlines)
        table.weightGrams = isWork ? nil : draft.weightGrams
        table.workKind = draft.workKind
        table.capacityKilograms = isWork ? draft.capacityKilograms : nil
        table.heightAdjustable = isWork ? draft.heightAdjustable : false
        table.minHeightMillimetres = isWork && draft.heightAdjustable ? draft.minHeightMillimetres : nil
        table.maxHeightMillimetres = isWork && draft.heightAdjustable ? draft.maxHeightMillimetres : nil
        table.purchaseDate = draft.purchaseDate
        table.purchasePrice = draft.purchasePrice
        table.currentValue = draft.currentValue
        table.purchaseSellerName = draft.purchaseSellerName.trimmingCharacters(in: .whitespacesAndNewlines)
        table.purchaseNotes = draft.purchaseNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        table.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        table.primaryImageID = draft.primaryImageID
        table.imageIDs = draft.imageIDs
        if isWork, table.linkedTreeID != nil {
            let treeID = table.linkedTreeID
            table.linkedTreeID = nil
            if table.status == .inUse { table.status = .available }
            if let treeID {
                table.history.append(
                    DisplayTableHistoryEntry(
                        kind: .unlinkedFromTree,
                        note: treeService.getTree(id: treeID).map(TreePresentation.registryLabel(for:)) ?? "",
                        relatedTreeID: treeID
                    )
                )
            }
        } else if previousRole == .work, draft.role == .display {
            table.linkedTreeID = nil
        }
        try updateTable(table)
    }

    func deleteTable(id: UUID) throws {
        if let table = getDisplayTable(id: id), table.linkedTreeID != nil {
            try unassign(tableID: id)
        }
        try repository.deleteDisplayTable(id: id)
        reload()
    }

    func assign(tableID: UUID, toTreeID treeID: UUID) throws {
        guard treeService.getTree(id: treeID) != nil else {
            throw DisplayTableServiceError.treeNotFound
        }
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        guard table.role == .display else {
            throw DisplayTableServiceError.workTableCannotLinkTree
        }
        if let previous = table.linkedTreeID, previous != treeID {
            table.linkedTreeID = nil
            if table.status == .inUse { table.status = .available }
            table.history.append(
                DisplayTableHistoryEntry(
                    kind: .unlinkedFromTree,
                    note: treeService.getTree(id: previous).map(TreePresentation.registryLabel(for:)) ?? "",
                    relatedTreeID: previous
                )
            )
            try updateTable(table)
            table = getDisplayTable(id: tableID) ?? table
        }
        guard table.status == .available || (table.status == .inUse && table.linkedTreeID == treeID) else {
            throw DisplayTableServiceError.notAvailable
        }
        if let existing = tables.first(where: { $0.linkedTreeID == treeID && $0.id != tableID }) {
            try unassign(tableID: existing.id)
            table = getDisplayTable(id: tableID) ?? table
        }
        table.status = .inUse
        table.linkedTreeID = treeID
        table.history.append(
            DisplayTableHistoryEntry(
                kind: .linkedToTree,
                note: TreePresentation.registryLabel(for: treeService.getTree(id: treeID)!),
                relatedTreeID: treeID
            )
        )
        try updateTable(table)
    }

    func unassign(tableID: UUID) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        let treeID = table.linkedTreeID
        table.linkedTreeID = nil
        if table.status == .inUse {
            table.status = .available
        }
        if let treeID {
            table.history.append(DisplayTableHistoryEntry(kind: .unlinkedFromTree, relatedTreeID: treeID))
        }
        try updateTable(table)
    }

    func markSold(tableID: UUID, date: Date, price: Decimal?, buyerName: String, notes: String) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        if table.linkedTreeID != nil {
            try unassign(tableID: tableID)
            table = getDisplayTable(id: tableID) ?? table
        }
        table.status = .sold
        table.saleDate = date
        table.salePrice = price
        table.saleBuyerName = buyerName.trimmingCharacters(in: .whitespacesAndNewlines)
        table.saleNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        table.history.append(DisplayTableHistoryEntry(kind: .sold, date: date, note: buyerName))
        try updateTable(table)
    }

    func markBroken(tableID: UUID, date: Date, reason: String, notes: String) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        if table.linkedTreeID != nil {
            try unassign(tableID: tableID)
            table = getDisplayTable(id: tableID) ?? table
        }
        table.status = .broken
        table.brokenDate = date
        table.brokenReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        table.brokenNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        table.history.append(DisplayTableHistoryEntry(kind: .broken, date: date, note: reason))
        try updateTable(table)
    }

    func markRetired(tableID: UUID, date: Date, notes: String) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        if table.linkedTreeID != nil {
            try unassign(tableID: tableID)
            table = getDisplayTable(id: tableID) ?? table
        }
        table.status = .retired
        table.retiredDate = date
        table.retiredNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        table.history.append(DisplayTableHistoryEntry(kind: .retired, date: date, note: notes))
        try updateTable(table)
    }

    func returnToAvailable(tableID: UUID) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        table.status = .available
        table.linkedTreeID = nil
        table.history.append(DisplayTableHistoryEntry(kind: .returnedToAvailable))
        try updateTable(table)
    }

    func setPrimaryImage(tableID: UUID, imageID: UUID) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        if !table.imageIDs.contains(imageID) {
            table.imageIDs.append(imageID)
        }
        table.primaryImageID = imageID
        try updateTable(table)
    }

    func removeImage(tableID: UUID, imageID: UUID) throws {
        guard var table = getDisplayTable(id: tableID) else {
            throw DisplayTableRepositoryError.notFound(tableID)
        }
        table.imageIDs.removeAll { $0 == imageID }
        if table.primaryImageID == imageID {
            table.primaryImageID = table.imageIDs.first
        }
        try updateTable(table)
    }

    static func preview(tables: [DisplayTable] = [], treeService: TreeService) -> DisplayTableService {
        DisplayTableService(
            repository: PreviewDisplayTableRepository(tables: tables),
            treeService: treeService
        )
    }
}
