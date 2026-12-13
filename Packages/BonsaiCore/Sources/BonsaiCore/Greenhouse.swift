//
//  Greenhouse.swift
//  BonsaiCore
//
//  Greenhouse / cold frame / polytunnel / heat tent — 1:1 with a Location.
//  Trees stand in the linked Location (Tree.locationID); this record holds
//  structure, systems, care, and economy for the building itself.
//

import Foundation

/// Physical form of the structure.
enum GreenhouseForm: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case freestanding
    case wallMounted
    case tunnel
    case polytunnel
    case heatTent
    case coldFrame
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .freestanding: "Freestanding"
        case .wallMounted: "Wall-mounted"
        case .tunnel: "Tunnel"
        case .polytunnel: "Polytunnel"
        case .heatTent: "Heat tent"
        case .coldFrame: "Cold frame"
        case .other: "Other"
        }
    }

    /// Reference Data Location Type name to create/link.
    var locationTypeName: String {
        switch self {
        case .coldFrame: "Cold Frame"
        default: "Greenhouse"
        }
    }

    /// Environment setting written onto the linked Location.
    var environmentSetting: LocationEnvironmentSetting {
        switch self {
        case .coldFrame: .coldGreenhouse
        case .tunnel, .polytunnel: .polytunnel
        case .freestanding, .wallMounted, .heatTent, .other: .greenhouse
        }
    }
}

enum GreenhouseFrameMaterial: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case aluminium
    case steel
    case wood
    case mixed
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .aluminium: "Aluminium"
        case .steel: "Steel"
        case .wood: "Wood"
        case .mixed: "Mixed"
        case .other: "Other"
        }
    }
}

enum GreenhouseGlazing: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case temperedGlass
    case polycarbonate
    case plexiglass
    case plasticFilm
    case mixed
    case other

    var id: Self { self }

    var title: String {
        switch self {
        case .temperedGlass: "Tempered glass"
        case .polycarbonate: "Polycarbonate"
        case .plexiglass: "Plexiglass"
        case .plasticFilm: "Plastic film"
        case .mixed: "Mixed"
        case .other: "Other"
        }
    }
}

enum GreenhouseOrigin: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case purchased
    case selfBuilt

    var id: Self { self }

    var title: String {
        switch self {
        case .purchased: "Purchased"
        case .selfBuilt: "Self-built"
        }
    }
}

/// One greenhouse (or cold frame / tunnel / heat tent) owned by the library.
struct Greenhouse: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    /// Linked Habitat Location — trees use this id as `locationID`.
    var locationID: UUID
    var gardenID: UUID
    var name: String
    var form: GreenhouseForm
    var frameMaterial: GreenhouseFrameMaterial?
    var glazing: GreenhouseGlazing?
    /// Optional glazing thickness in millimetres (e.g. 4, 6, 10).
    var glazingThicknessMillimetres: Int?
    var constructionNotes: String

    var hasAutoWatering: Bool
    var autoWateringNotes: String
    var hasPower: Bool
    var hasLighting: Bool
    var hasHeating: Bool

    var needsSnowCheck: Bool
    var lastSnowCheckDate: Date?
    var needsWashAfterWinter: Bool
    var lastWashYear: Int?
    var temperatureCheckNotes: String

    var origin: GreenhouseOrigin
    var cost: Double?
    var brand: String
    var supplierName: String
    var supplierContact: String

    var notes: String
    var isActive: Bool
    var createdDate: Date
    var modifiedDate: Date

    init(
        id: UUID = UUID(),
        locationID: UUID,
        gardenID: UUID,
        name: String,
        form: GreenhouseForm = .freestanding,
        frameMaterial: GreenhouseFrameMaterial? = nil,
        glazing: GreenhouseGlazing? = nil,
        glazingThicknessMillimetres: Int? = nil,
        constructionNotes: String = "",
        hasAutoWatering: Bool = false,
        autoWateringNotes: String = "",
        hasPower: Bool = false,
        hasLighting: Bool = false,
        hasHeating: Bool = false,
        needsSnowCheck: Bool = true,
        lastSnowCheckDate: Date? = nil,
        needsWashAfterWinter: Bool = true,
        lastWashYear: Int? = nil,
        temperatureCheckNotes: String = "",
        origin: GreenhouseOrigin = .purchased,
        cost: Double? = nil,
        brand: String = "",
        supplierName: String = "",
        supplierContact: String = "",
        notes: String = "",
        isActive: Bool = true,
        createdDate: Date = .now,
        modifiedDate: Date = .now
    ) {
        self.id = id
        self.locationID = locationID
        self.gardenID = gardenID
        self.name = name
        self.form = form
        self.frameMaterial = frameMaterial
        self.glazing = glazing
        self.glazingThicknessMillimetres = glazingThicknessMillimetres
        self.constructionNotes = constructionNotes
        self.hasAutoWatering = hasAutoWatering
        self.autoWateringNotes = autoWateringNotes
        self.hasPower = hasPower
        self.hasLighting = hasLighting
        self.hasHeating = hasHeating
        self.needsSnowCheck = needsSnowCheck
        self.lastSnowCheckDate = lastSnowCheckDate
        self.needsWashAfterWinter = needsWashAfterWinter
        self.lastWashYear = lastWashYear
        self.temperatureCheckNotes = temperatureCheckNotes
        self.origin = origin
        self.cost = cost
        self.brand = brand
        self.supplierName = supplierName
        self.supplierContact = supplierContact
        self.notes = notes
        self.isActive = isActive
        self.createdDate = createdDate
        self.modifiedDate = modifiedDate
    }
}

/// Draft for Add Greenhouse.
struct NewGreenhouseDraft: Hashable, Sendable {
    var name: String = ""
    var gardenID: UUID?
    var form: GreenhouseForm = .freestanding
    var frameMaterial: GreenhouseFrameMaterial?
    var glazing: GreenhouseGlazing?
    var glazingThicknessMillimetres: Int?
    var constructionNotes: String = ""
    var hasAutoWatering: Bool = false
    var autoWateringNotes: String = ""
    var hasPower: Bool = false
    var hasLighting: Bool = false
    var hasHeating: Bool = false
    var needsSnowCheck: Bool = true
    var needsWashAfterWinter: Bool = true
    var temperatureCheckNotes: String = ""
    var origin: GreenhouseOrigin = .purchased
    var cost: Double?
    var brand: String = ""
    var supplierName: String = ""
    var supplierContact: String = ""
    var notes: String = ""
}
