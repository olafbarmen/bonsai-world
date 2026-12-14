//
//  GreenhouseService.swift
//  Bonsai World
//
//  Greenhouses are 1:1 with Locations. Add Greenhouse creates (or links) the
//  Location so trees can stand there. Locations never auto-enter this list.
//

import Foundation
import Observation

enum GreenhouseServiceError: Error, LocalizedError, Sendable {
    case missingName
    case missingGarden
    case missingLocationType
    case locationSaveFailed
    case treesStillPresent

    var errorDescription: String? {
        switch self {
        case .missingName:
            return "Enter a name for the greenhouse."
        case .missingGarden:
            return "Choose a garden."
        case .missingLocationType:
            return "Reference Data is missing the Greenhouse or Cold Frame location type."
        case .locationSaveFailed:
            return "The linked Location could not be saved."
        case .treesStillPresent:
            return "Move or reassign trees before deleting this greenhouse."
        }
    }
}

@Observable
@MainActor
final class GreenhouseService {
    private let repository: any GreenhouseRepository
    private let referenceDataManager: ReferenceDataManager
    private let treeService: TreeService

    private(set) var greenhouses: [Greenhouse]

    init(
        repository: any GreenhouseRepository,
        referenceDataManager: ReferenceDataManager,
        treeService: TreeService
    ) {
        self.repository = repository
        self.referenceDataManager = referenceDataManager
        self.treeService = treeService
        self.greenhouses = repository.getAllGreenhouses()
    }

    private func reload() {
        greenhouses = repository.getAllGreenhouses()
    }

    /// One-shot restore after the purge: put Greenhouse rows back from existing
    /// Locations so the grower can delete manually. Does not run again.
    /// Ongoing rule remains: only Add Greenhouse adds to this list.
    @discardableResult
    func restoreGreenhousesFromLocationsForManualCleanupIfNeeded() -> Int {
        let key = "bw.greenhouses.restoredForManualCleanup.v1"
        guard !UserDefaults.standard.bool(forKey: key) else { return 0 }

        _ = referenceDataManager.revision
        let linked = Set(greenhouses.map(\.locationID))
        let typeByID = Dictionary(
            uniqueKeysWithValues: referenceDataManager.locationTypesForPicker().map { ($0.id, $0) }
        )
        let candidates = referenceDataManager.locationsForCloudSync.filter { location in
            guard !linked.contains(location.id) else { return false }
            return Self.isGreenhouseLocation(location, typeName: typeByID[location.locationTypeID]?.name)
        }

        var created = 0
        let now = Date.now
        for location in candidates {
            let form = Self.inferredForm(for: location, typeName: typeByID[location.locationTypeID]?.name)
            let greenhouse = Greenhouse(
                locationID: location.id,
                gardenID: location.gardenID,
                name: location.name,
                form: form,
                hasHeating: form == .heatTent,
                needsSnowCheck: form == .freestanding || form == .wallMounted,
                needsWashAfterWinter: true,
                notes: location.notes,
                isActive: location.isActive,
                createdDate: now,
                modifiedDate: now
            )
            do {
                _ = try repository.createGreenhouse(greenhouse)
                created += 1
            } catch {
                continue
            }
        }
        UserDefaults.standard.set(true, forKey: key)
        if created > 0 { reload() }
        return created
    }

    private static func isGreenhouseLocation(_ location: LocationReference, typeName: String?) -> Bool {
        if let setting = location.environment.setting, setting.needsGreenhouseSpringCheck {
            return true
        }
        let type = (typeName ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if type == "greenhouse" || type == "cold frame" || type == "polytunnel" {
            return true
        }
        let name = location.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let markers = ["drivhus", "kaldbenk", "polytunnel", "veksthus", "varmetelt", "tunnel"]
        return markers.contains { name.contains($0) }
    }

    private static func inferredForm(for location: LocationReference, typeName: String?) -> GreenhouseForm {
        let name = location.name.lowercased()
        if name.contains("kaldbenk") || name.contains("cold frame") {
            return .coldFrame
        }
        if name.contains("varmetelt") || name.contains("heat tent") || name.contains("telt") {
            return .heatTent
        }
        if name.contains("vegg") || name.contains("wall") {
            return .wallMounted
        }
        if name.contains("polytunnel") {
            return .polytunnel
        }
        if name.contains("tunnel") {
            return .tunnel
        }
        switch location.environment.setting {
        case .coldGreenhouse: return .coldFrame
        case .polytunnel: return .polytunnel
        case .greenhouse, .indoor, .outdoor, .none: break
        }
        let type = (typeName ?? "").lowercased()
        if type == "cold frame" { return .coldFrame }
        if type == "polytunnel" { return .polytunnel }
        return .freestanding
    }

    func greenhouse(id: UUID) -> Greenhouse? {
        greenhouses.first { $0.id == id }
    }

    func greenhouse(locationID: UUID) -> Greenhouse? {
        greenhouses.first { $0.locationID == locationID }
    }

    func greenhouses(inGarden gardenID: UUID) -> [Greenhouse] {
        greenhouses
            .filter { $0.gardenID == gardenID && $0.isActive }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func trees(in greenhouse: Greenhouse) -> [Tree] {
        treeService.trees(at: greenhouse.locationID)
    }

    @discardableResult
    func create(from draft: NewGreenhouseDraft) throws -> Greenhouse {
        let trimmed = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw GreenhouseServiceError.missingName }
        guard let gardenID = draft.gardenID else { throw GreenhouseServiceError.missingGarden }
        guard let locationTypeID = locationTypeID(named: draft.form.locationTypeName) else {
            throw GreenhouseServiceError.missingLocationType
        }

        let locationID = try resolveLocationIDForNewGreenhouse(
            name: trimmed,
            gardenID: gardenID,
            locationTypeID: locationTypeID,
            form: draft.form
        )

        let now = Date.now
        let greenhouse = Greenhouse(
            locationID: locationID,
            gardenID: gardenID,
            name: trimmed,
            form: draft.form,
            frameMaterial: draft.frameMaterial,
            glazing: draft.glazing,
            glazingThicknessMillimetres: draft.glazingThicknessMillimetres,
            constructionNotes: draft.constructionNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            hasAutoWatering: draft.hasAutoWatering,
            autoWateringNotes: draft.autoWateringNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            hasPower: draft.hasPower,
            hasLighting: draft.hasLighting,
            hasHeating: draft.hasHeating || draft.form == .heatTent,
            needsSnowCheck: draft.needsSnowCheck,
            needsWashAfterWinter: draft.needsWashAfterWinter,
            temperatureCheckNotes: draft.temperatureCheckNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            origin: draft.origin,
            cost: draft.cost,
            brand: draft.brand.trimmingCharacters(in: .whitespacesAndNewlines),
            supplierName: draft.supplierName.trimmingCharacters(in: .whitespacesAndNewlines),
            supplierContact: draft.supplierContact.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdDate: now,
            modifiedDate: now
        )

        let created = try repository.createGreenhouse(greenhouse)
        reload()
        return created
    }

    @discardableResult
    func update(_ greenhouse: Greenhouse) throws -> Greenhouse {
        var updated = greenhouse
        updated.name = greenhouse.name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.modifiedDate = .now
        guard !updated.name.isEmpty else { throw GreenhouseServiceError.missingName }

        syncLinkedLocation(from: updated)

        let saved = try repository.updateGreenhouse(updated)
        reload()
        return saved
    }

    func markSnowChecked(id: UUID, date: Date = .now) throws {
        guard var item = greenhouse(id: id) else {
            throw GreenhouseRepositoryError.notFound(id)
        }
        item.lastSnowCheckDate = date
        item.modifiedDate = .now
        _ = try repository.updateGreenhouse(item)
        reload()
    }

    func markWashed(id: UUID, year: Int = Calendar.current.component(.year, from: .now)) throws {
        guard var item = greenhouse(id: id) else {
            throw GreenhouseRepositoryError.notFound(id)
        }
        item.lastWashYear = year
        item.modifiedDate = .now
        _ = try repository.updateGreenhouse(item)
        reload()
    }

    func markSpringCheckDone(id: UUID, year: Int = Calendar.current.component(.year, from: .now)) throws {
        guard let item = greenhouse(id: id) else {
            throw GreenhouseRepositoryError.notFound(id)
        }
        referenceDataManager.setGreenhouseSpringCheckYear(id: item.locationID, year: year)
    }

    func delete(id: UUID, deleteLinkedLocation: Bool = true) throws {
        guard let item = greenhouse(id: id) else {
            throw GreenhouseRepositoryError.notFound(id)
        }
        if !treeService.trees(at: item.locationID).isEmpty {
            throw GreenhouseServiceError.treesStillPresent
        }
        try repository.deleteGreenhouse(id: id)
        if deleteLinkedLocation {
            referenceDataManager.delete(item.locationID, in: .locations)
        }
        reload()
    }

    private func syncLinkedLocation(from greenhouse: Greenhouse) {
        guard var location = referenceDataManager.location(id: greenhouse.locationID) else { return }
        location.name = greenhouse.name
        location.gardenID = greenhouse.gardenID
        location.isActive = greenhouse.isActive
        location.environment.setting = greenhouse.form.environmentSetting
        if let typeID = locationTypeID(named: greenhouse.form.locationTypeName) {
            location.locationTypeID = typeID
        }
        location.modifiedDate = .now
        referenceDataManager.restoreLocation(location)
    }

    /// Add Greenhouse → Location. Reuses an existing same-named Location in the garden
    /// so cleanup of auto-listed rows does not block re-adding the structure.
    private func resolveLocationIDForNewGreenhouse(
        name: String,
        gardenID: UUID,
        locationTypeID: UUID,
        form: GreenhouseForm
    ) throws -> UUID {
        if let existing = referenceDataManager.locations(inGarden: gardenID).first(where: {
            $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
        }) {
            if greenhouse(locationID: existing.id) != nil {
                throw GreenhouseServiceError.locationSaveFailed
            }
            var linked = existing
            linked.locationTypeID = locationTypeID
            linked.environment.setting = form.environmentSetting
            linked.modifiedDate = .now
            referenceDataManager.restoreLocation(linked)
            return existing.id
        }

        var environment = LocationEnvironmentProfile.unset
        environment.setting = form.environmentSetting
        let locationDraft = LocationReferenceDraft(
            id: UUID(),
            entityID: nil,
            name: name,
            gardenID: gardenID,
            locationTypeID: locationTypeID,
            locationDescription: "",
            notes: "",
            sortOrder: referenceDataManager.nextSortOrder(in: .locations),
            isActive: true,
            isSystemSeed: false,
            geographicPosition: nil,
            environment: environment,
            greenhouseSpringCheckYear: nil
        )
        switch referenceDataManager.saveLocation(locationDraft) {
        case .success(let id):
            return id
        case .failure:
            throw GreenhouseServiceError.locationSaveFailed
        }
    }

    private func locationTypeID(named name: String) -> UUID? {
        referenceDataManager.locationTypesForPicker()
            .first { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }?
            .id
    }
}
