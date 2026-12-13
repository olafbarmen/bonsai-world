//
//  DisplayTable.swift
//  BonsaiCore
//
//  Exhibition / display table inventory — first-class object like Pot.
//  Sidebar label: Tables. Code name DisplayTable avoids “Table” ambiguity.
//

import Foundation

/// Display (exhibition) vs Work (turntable, lift, bench).
enum DisplayTableRole: String, Codable, Hashable, Sendable, CaseIterable {
    case display
    case work

    var title: String {
        switch self {
        case .display: "Display"
        case .work: "Work"
        }
    }
}

/// Work-table kind — only meaningful when ``DisplayTableRole`` is `.work`.
enum DisplayTableWorkKind: String, Codable, Hashable, Sendable, CaseIterable {
    case turntable
    case lift
    case bench
    case other

    var title: String {
        switch self {
        case .turntable: "Turntable"
        case .lift: "Lift"
        case .bench: "Bench"
        case .other: "Other"
        }
    }
}

/// Lifecycle for a display table (no Reserved — tables are not held for repotting).
enum DisplayTableStatus: String, Codable, Hashable, Sendable, CaseIterable {
    case available
    case inUse
    case sold
    case broken
    case retired

    var title: String {
        switch self {
        case .available: "Available"
        case .inUse: "In Use"
        case .sold: "Sold"
        case .broken: "Broken"
        case .retired: "Retired"
        }
    }
}

/// Append-only lifecycle event for a display table.
struct DisplayTableHistoryEntry: Identifiable, Hashable, Sendable, Codable {
    enum Kind: String, Codable, Hashable, Sendable {
        case created
        case purchased
        case linkedToTree
        case unlinkedFromTree
        case sold
        case broken
        case retired
        case returnedToAvailable

        var title: String {
            switch self {
            case .created: "Added to Inventory"
            case .purchased: "Purchased"
            case .linkedToTree: "Linked to Tree"
            case .unlinkedFromTree: "Unlinked from Tree"
            case .sold: "Sold"
            case .broken: "Broken"
            case .retired: "Retired"
            case .returnedToAvailable: "Returned to Available"
            }
        }
    }

    var id: UUID
    var kind: Kind
    var date: Date
    var note: String
    var relatedTreeID: UUID?

    init(
        id: UUID = UUID(),
        kind: Kind,
        date: Date = .now,
        note: String = "",
        relatedTreeID: UUID? = nil
    ) {
        self.id = id
        self.kind = kind
        self.date = date
        self.note = note
        self.relatedTreeID = relatedTreeID
    }
}

/// One table in the grower’s inventory — Display (exhibition) or Work (workshop).
struct DisplayTable: Identifiable, Hashable, Sendable {
    var id: UUID

    // MARK: - Identity

    /// Display vs Work — sections in Tables list.
    var role: DisplayTableRole
    var name: String
    /// Free-text type for Display (e.g. Accent, Shohin stand). Work uses ``workKind``.
    var tableType: String
    /// Free-text maker / workshop.
    var maker: String
    var countryOrigin: String

    // MARK: - Dating

    var madeYear: Int?

    // MARK: - Physical

    var lengthMillimetres: Int?
    var widthMillimetres: Int?
    var heightMillimetres: Int?
    /// From ``PotColorPalette`` (same list as pots / tree pot colour).
    var color: String
    /// Wood species (tresort), free text — e.g. Keyaki, Rosewood, Zelkova. Display.
    var woodSpecies: String
    var finish: String
    var shape: String
    var condition: String
    /// Optional weight in grams (useful for show transport). Display.
    var weightGrams: Int?

    // MARK: - Work (role == .work)

    var workKind: DisplayTableWorkKind
    /// Rated load capacity in kilograms.
    var capacityKilograms: Int?
    var heightAdjustable: Bool
    var minHeightMillimetres: Int?
    var maxHeightMillimetres: Int?

    // MARK: - Purchase

    var purchaseDate: Date?
    var purchasePrice: Decimal?
    var currentValue: Decimal?
    var purchaseSellerName: String
    var purchaseNotes: String

    // MARK: - Status / use

    var status: DisplayTableStatus
    /// Tree currently using this table for display, if any. Display role only.
    var linkedTreeID: UUID?

    // MARK: - Sale / broken / retired

    var saleDate: Date?
    var salePrice: Decimal?
    var saleBuyerName: String
    var saleNotes: String
    var brokenDate: Date?
    var brokenReason: String
    var brokenNotes: String
    var retiredDate: Date?
    var retiredNotes: String

    // MARK: - Notes / media / history

    var notes: String
    var primaryImageID: UUID?
    var imageIDs: [UUID]
    var history: [DisplayTableHistoryEntry]
    var createdDate: Date
    var modifiedDate: Date

    var listImageID: UUID? { primaryImageID ?? imageIDs.first }

    init(
        id: UUID = UUID(),
        role: DisplayTableRole = .display,
        name: String = "",
        tableType: String = "",
        maker: String = "",
        countryOrigin: String = "",
        madeYear: Int? = nil,
        lengthMillimetres: Int? = nil,
        widthMillimetres: Int? = nil,
        heightMillimetres: Int? = nil,
        color: String = "",
        woodSpecies: String = "",
        finish: String = "",
        shape: String = "",
        condition: String = "",
        weightGrams: Int? = nil,
        workKind: DisplayTableWorkKind = .turntable,
        capacityKilograms: Int? = nil,
        heightAdjustable: Bool = false,
        minHeightMillimetres: Int? = nil,
        maxHeightMillimetres: Int? = nil,
        purchaseDate: Date? = nil,
        purchasePrice: Decimal? = nil,
        currentValue: Decimal? = nil,
        purchaseSellerName: String = "",
        purchaseNotes: String = "",
        status: DisplayTableStatus = .available,
        linkedTreeID: UUID? = nil,
        saleDate: Date? = nil,
        salePrice: Decimal? = nil,
        saleBuyerName: String = "",
        saleNotes: String = "",
        brokenDate: Date? = nil,
        brokenReason: String = "",
        brokenNotes: String = "",
        retiredDate: Date? = nil,
        retiredNotes: String = "",
        notes: String = "",
        primaryImageID: UUID? = nil,
        imageIDs: [UUID] = [],
        history: [DisplayTableHistoryEntry] = [],
        createdDate: Date = .now,
        modifiedDate: Date = .now
    ) {
        self.id = id
        self.role = role
        self.name = name
        self.tableType = tableType
        self.maker = maker
        self.countryOrigin = countryOrigin
        self.madeYear = madeYear
        self.lengthMillimetres = lengthMillimetres
        self.widthMillimetres = widthMillimetres
        self.heightMillimetres = heightMillimetres
        self.color = color
        self.woodSpecies = woodSpecies
        self.finish = finish
        self.shape = shape
        self.condition = condition
        self.weightGrams = weightGrams
        self.workKind = workKind
        self.capacityKilograms = capacityKilograms
        self.heightAdjustable = heightAdjustable
        self.minHeightMillimetres = minHeightMillimetres
        self.maxHeightMillimetres = maxHeightMillimetres
        self.purchaseDate = purchaseDate
        self.purchasePrice = purchasePrice
        self.currentValue = currentValue
        self.purchaseSellerName = purchaseSellerName
        self.purchaseNotes = purchaseNotes
        self.status = status
        self.linkedTreeID = role == .display ? linkedTreeID : nil
        self.saleDate = saleDate
        self.salePrice = salePrice
        self.saleBuyerName = saleBuyerName
        self.saleNotes = saleNotes
        self.brokenDate = brokenDate
        self.brokenReason = brokenReason
        self.brokenNotes = brokenNotes
        self.retiredDate = retiredDate
        self.retiredNotes = retiredNotes
        self.notes = notes
        self.primaryImageID = primaryImageID
        self.imageIDs = imageIDs
        self.history = history
        self.createdDate = createdDate
        self.modifiedDate = modifiedDate
    }
}

extension DisplayTable: Codable {
    enum CodingKeys: String, CodingKey {
        case id, role, name, tableType, maker, countryOrigin, madeYear
        case lengthMillimetres, widthMillimetres, heightMillimetres
        case color, woodSpecies, finish, shape, condition, weightGrams
        case workKind, capacityKilograms, heightAdjustable, minHeightMillimetres, maxHeightMillimetres
        case purchaseDate, purchasePrice, currentValue, purchaseSellerName, purchaseNotes
        case status, linkedTreeID
        case saleDate, salePrice, saleBuyerName, saleNotes
        case brokenDate, brokenReason, brokenNotes
        case retiredDate, retiredNotes
        case notes, primaryImageID, imageIDs, history, createdDate, modifiedDate
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        role = try c.decodeIfPresent(DisplayTableRole.self, forKey: .role) ?? .display
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        tableType = try c.decodeIfPresent(String.self, forKey: .tableType) ?? ""
        maker = try c.decodeIfPresent(String.self, forKey: .maker) ?? ""
        countryOrigin = try c.decodeIfPresent(String.self, forKey: .countryOrigin) ?? ""
        madeYear = try c.decodeIfPresent(Int.self, forKey: .madeYear)
        lengthMillimetres = try c.decodeIfPresent(Int.self, forKey: .lengthMillimetres)
        widthMillimetres = try c.decodeIfPresent(Int.self, forKey: .widthMillimetres)
        heightMillimetres = try c.decodeIfPresent(Int.self, forKey: .heightMillimetres)
        color = try c.decodeIfPresent(String.self, forKey: .color) ?? ""
        woodSpecies = try c.decodeIfPresent(String.self, forKey: .woodSpecies) ?? ""
        finish = try c.decodeIfPresent(String.self, forKey: .finish) ?? ""
        shape = try c.decodeIfPresent(String.self, forKey: .shape) ?? ""
        condition = try c.decodeIfPresent(String.self, forKey: .condition) ?? ""
        weightGrams = try c.decodeIfPresent(Int.self, forKey: .weightGrams)
        workKind = try c.decodeIfPresent(DisplayTableWorkKind.self, forKey: .workKind) ?? .turntable
        capacityKilograms = try c.decodeIfPresent(Int.self, forKey: .capacityKilograms)
        heightAdjustable = try c.decodeIfPresent(Bool.self, forKey: .heightAdjustable) ?? false
        minHeightMillimetres = try c.decodeIfPresent(Int.self, forKey: .minHeightMillimetres)
        maxHeightMillimetres = try c.decodeIfPresent(Int.self, forKey: .maxHeightMillimetres)
        purchaseDate = try c.decodeIfPresent(Date.self, forKey: .purchaseDate)
        purchasePrice = try c.decodeIfPresent(Decimal.self, forKey: .purchasePrice)
        currentValue = try c.decodeIfPresent(Decimal.self, forKey: .currentValue)
        purchaseSellerName = try c.decodeIfPresent(String.self, forKey: .purchaseSellerName) ?? ""
        purchaseNotes = try c.decodeIfPresent(String.self, forKey: .purchaseNotes) ?? ""
        status = try c.decodeIfPresent(DisplayTableStatus.self, forKey: .status) ?? .available
        let linked = try c.decodeIfPresent(UUID.self, forKey: .linkedTreeID)
        linkedTreeID = role == .display ? linked : nil
        saleDate = try c.decodeIfPresent(Date.self, forKey: .saleDate)
        salePrice = try c.decodeIfPresent(Decimal.self, forKey: .salePrice)
        saleBuyerName = try c.decodeIfPresent(String.self, forKey: .saleBuyerName) ?? ""
        saleNotes = try c.decodeIfPresent(String.self, forKey: .saleNotes) ?? ""
        brokenDate = try c.decodeIfPresent(Date.self, forKey: .brokenDate)
        brokenReason = try c.decodeIfPresent(String.self, forKey: .brokenReason) ?? ""
        brokenNotes = try c.decodeIfPresent(String.self, forKey: .brokenNotes) ?? ""
        retiredDate = try c.decodeIfPresent(Date.self, forKey: .retiredDate)
        retiredNotes = try c.decodeIfPresent(String.self, forKey: .retiredNotes) ?? ""
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        primaryImageID = try c.decodeIfPresent(UUID.self, forKey: .primaryImageID)
        imageIDs = try c.decodeIfPresent([UUID].self, forKey: .imageIDs) ?? []
        history = try c.decodeIfPresent([DisplayTableHistoryEntry].self, forKey: .history) ?? []
        createdDate = try c.decodeIfPresent(Date.self, forKey: .createdDate) ?? .now
        modifiedDate = try c.decodeIfPresent(Date.self, forKey: .modifiedDate) ?? createdDate
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(role, forKey: .role)
        try c.encode(name, forKey: .name)
        try c.encode(tableType, forKey: .tableType)
        try c.encode(maker, forKey: .maker)
        try c.encode(countryOrigin, forKey: .countryOrigin)
        try c.encodeIfPresent(madeYear, forKey: .madeYear)
        try c.encodeIfPresent(lengthMillimetres, forKey: .lengthMillimetres)
        try c.encodeIfPresent(widthMillimetres, forKey: .widthMillimetres)
        try c.encodeIfPresent(heightMillimetres, forKey: .heightMillimetres)
        try c.encode(color, forKey: .color)
        try c.encode(woodSpecies, forKey: .woodSpecies)
        try c.encode(finish, forKey: .finish)
        try c.encode(shape, forKey: .shape)
        try c.encode(condition, forKey: .condition)
        try c.encodeIfPresent(weightGrams, forKey: .weightGrams)
        try c.encode(workKind, forKey: .workKind)
        try c.encodeIfPresent(capacityKilograms, forKey: .capacityKilograms)
        try c.encode(heightAdjustable, forKey: .heightAdjustable)
        try c.encodeIfPresent(minHeightMillimetres, forKey: .minHeightMillimetres)
        try c.encodeIfPresent(maxHeightMillimetres, forKey: .maxHeightMillimetres)
        try c.encodeIfPresent(purchaseDate, forKey: .purchaseDate)
        try c.encodeIfPresent(purchasePrice, forKey: .purchasePrice)
        try c.encodeIfPresent(currentValue, forKey: .currentValue)
        try c.encode(purchaseSellerName, forKey: .purchaseSellerName)
        try c.encode(purchaseNotes, forKey: .purchaseNotes)
        try c.encode(status, forKey: .status)
        try c.encodeIfPresent(linkedTreeID, forKey: .linkedTreeID)
        try c.encodeIfPresent(saleDate, forKey: .saleDate)
        try c.encodeIfPresent(salePrice, forKey: .salePrice)
        try c.encode(saleBuyerName, forKey: .saleBuyerName)
        try c.encode(saleNotes, forKey: .saleNotes)
        try c.encodeIfPresent(brokenDate, forKey: .brokenDate)
        try c.encode(brokenReason, forKey: .brokenReason)
        try c.encode(brokenNotes, forKey: .brokenNotes)
        try c.encodeIfPresent(retiredDate, forKey: .retiredDate)
        try c.encode(retiredNotes, forKey: .retiredNotes)
        try c.encode(notes, forKey: .notes)
        try c.encodeIfPresent(primaryImageID, forKey: .primaryImageID)
        try c.encode(imageIDs, forKey: .imageIDs)
        try c.encode(history, forKey: .history)
        try c.encode(createdDate, forKey: .createdDate)
        try c.encode(modifiedDate, forKey: .modifiedDate)
    }
}
