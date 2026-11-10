//
//  SeedBatch.swift
//  BonsaiCore
//
//  Seed Batch — one propagation unit (bag of seeds), not individual Trees.
//  Species stratification profiles remain the botanical source of truth.
//

import Foundation

enum SeedBatchStage: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case planned
    case stratifying
    case readyToSow
    case sown
    case germinating
    case seedling
    case developing
    case completed
    case failed
    case archived

    var id: Self { self }

    var title: String {
        switch self {
        case .planned: "Planned"
        case .stratifying: "Stratifying"
        case .readyToSow: "Ready to Sow"
        case .sown: "Sown"
        case .germinating: "Germinating"
        case .seedling: "Seedling"
        case .developing: "Developing"
        case .completed: "Completed"
        case .failed: "Failed"
        case .archived: "Archived"
        }
    }

    var isActive: Bool {
        switch self {
        case .completed, .failed, .archived: false
        default: true
        }
    }

    /// Next stage for field Advance Stage (active path only).
    var nextActiveStage: SeedBatchStage? {
        let path: [SeedBatchStage] = [
            .planned, .stratifying, .readyToSow, .sown, .germinating, .seedling, .developing
        ]
        guard let index = path.firstIndex(of: self), index + 1 < path.count else { return nil }
        return path[index + 1]
    }
}

enum SeedBatchEventKind: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case created
    case stratificationStarted
    case moistureChecked
    case moldDetected
    case moldRemoved
    case stratificationCompleted
    case seedsSown
    case firstGermination
    case germinationCountUpdated
    case seedlingLoss
    case seedlingsMoved
    case locationChanged
    case soilMixChanged
    case seedlingSeparated
    case treeCreated
    case treatmentExtended
    case treatmentStoppedEarly
    case checkCompleted
    case viableCountUpdated
    case discarded
    case failed
    case archived
    case noteAdded
    case photoAdded

    var id: Self { self }

    var title: String {
        switch self {
        case .created: "Seed batch created"
        case .stratificationStarted: "Stratification started"
        case .moistureChecked: "Moisture checked"
        case .moldDetected: "Mold detected"
        case .moldRemoved: "Mold removed"
        case .stratificationCompleted: "Stratification completed"
        case .seedsSown: "Seeds sown"
        case .firstGermination: "First germination"
        case .germinationCountUpdated: "Germination count updated"
        case .seedlingLoss: "Seedling loss recorded"
        case .seedlingsMoved: "Seedlings moved"
        case .locationChanged: "Location changed"
        case .soilMixChanged: "Soil mix changed"
        case .seedlingSeparated: "Seedlings separated"
        case .treeCreated: "Tree created"
        case .treatmentExtended: "Treatment extended"
        case .treatmentStoppedEarly: "Treatment stopped early"
        case .checkCompleted: "Check completed"
        case .viableCountUpdated: "Viable seed count updated"
        case .discarded: "Seeds discarded"
        case .failed: "Batch failed"
        case .archived: "Batch archived"
        case .noteAdded: "Note added"
        case .photoAdded: "Photo added"
        }
    }
}

struct SeedBatchEvent: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var date: Date
    var kind: SeedBatchEventKind
    var quantity: Int?
    var notes: String
    var imageID: UUID?
    var locationID: UUID?
    var soilMixID: UUID?
    /// When true, this event records a user decision that differs from the scientific recommendation.
    var isUserDecision: Bool

    init(
        id: UUID = UUID(),
        date: Date = .now,
        kind: SeedBatchEventKind,
        quantity: Int? = nil,
        notes: String = "",
        imageID: UUID? = nil,
        locationID: UUID? = nil,
        soilMixID: UUID? = nil,
        isUserDecision: Bool = false
    ) {
        self.id = id
        self.date = date
        self.kind = kind
        self.quantity = quantity
        self.notes = notes
        self.imageID = imageID
        self.locationID = locationID
        self.soilMixID = soilMixID
        self.isUserDecision = isUserDecision
    }
}

/// One phase copied from the species profile when stratification starts.
struct SeedBatchTreatmentPhase: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var order: Int
    var phaseType: StratificationPhaseType
    var recommendedTemperatureMin: Double?
    var recommendedTemperatureMax: Double?
    var recommendedDurationMinDays: Int?
    var recommendedDurationMaxDays: Int?
    /// User-selected duration within or outside the recommended range.
    var selectedDurationDays: Int?
    var isUserAdjustedDuration: Bool
    var mediumDescription: String
    /// Optional link to a Seeds-tagged soil mix used as treatment medium.
    var soilMixID: UUID?
    var startedAt: Date?
    var targetEndAt: Date?
    var completedAt: Date?
    var notes: String

    init(
        id: UUID = UUID(),
        order: Int,
        phaseType: StratificationPhaseType,
        recommendedTemperatureMin: Double? = nil,
        recommendedTemperatureMax: Double? = nil,
        recommendedDurationMinDays: Int? = nil,
        recommendedDurationMaxDays: Int? = nil,
        selectedDurationDays: Int? = nil,
        isUserAdjustedDuration: Bool = false,
        mediumDescription: String = "",
        soilMixID: UUID? = nil,
        startedAt: Date? = nil,
        targetEndAt: Date? = nil,
        completedAt: Date? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.order = order
        self.phaseType = phaseType
        self.recommendedTemperatureMin = recommendedTemperatureMin
        self.recommendedTemperatureMax = recommendedTemperatureMax
        self.recommendedDurationMinDays = recommendedDurationMinDays
        self.recommendedDurationMaxDays = recommendedDurationMaxDays
        self.selectedDurationDays = selectedDurationDays
        self.isUserAdjustedDuration = isUserAdjustedDuration
        self.mediumDescription = mediumDescription
        self.soilMixID = soilMixID
        self.startedAt = startedAt
        self.targetEndAt = targetEndAt
        self.completedAt = completedAt
        self.notes = notes
    }
}

struct SeedBatch: Identifiable, Hashable, Sendable {
    var id: UUID
    /// Display code e.g. `AP-2026-01`.
    var batchCode: String
    var speciesID: UUID
    /// Snapshot for display if Botanical Library entry changes later.
    var botanicalName: String
    /// Optional personal name — same role as Tree.nickname.
    var nickname: String
    var commonName: String
    var source: String
    var collectionDate: Date?
    var acquisitionDate: Date?
    var seedYear: Int
    var initialSeedCount: Int
    var viableSeedCount: Int
    var stratifiedSeedCount: Int
    var sownSeedCount: Int
    var germinatedSeedCount: Int
    var survivingSeedlingCount: Int
    var selectedTreeCount: Int
    var discardedSeedCount: Int
    var createdTreeIDs: [UUID]
    var stage: SeedBatchStage
    var locationID: UUID?
    var soilMixID: UUID?
    var containerDescription: String
    var treatmentPhases: [SeedBatchTreatmentPhase]
    var currentTreatmentPhaseIndex: Int
    var checkIntervalDays: Int
    var nextCheckTaskID: UUID?
    var treatmentCompleteTaskID: UUID?
    var events: [SeedBatchEvent]
    var imageIDs: [UUID]
    /// Preferred gallery image. Nil falls back to `imageIDs.first`.
    var primaryImageID: UUID?
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        batchCode: String,
        speciesID: UUID,
        botanicalName: String,
        nickname: String = "",
        commonName: String = "",
        source: String = "",
        collectionDate: Date? = nil,
        acquisitionDate: Date? = nil,
        seedYear: Int,
        initialSeedCount: Int,
        viableSeedCount: Int? = nil,
        stratifiedSeedCount: Int = 0,
        sownSeedCount: Int = 0,
        germinatedSeedCount: Int = 0,
        survivingSeedlingCount: Int = 0,
        selectedTreeCount: Int = 0,
        discardedSeedCount: Int = 0,
        createdTreeIDs: [UUID] = [],
        stage: SeedBatchStage = .planned,
        locationID: UUID? = nil,
        soilMixID: UUID? = nil,
        containerDescription: String = "",
        treatmentPhases: [SeedBatchTreatmentPhase] = [],
        currentTreatmentPhaseIndex: Int = 0,
        checkIntervalDays: Int = 7,
        nextCheckTaskID: UUID? = nil,
        treatmentCompleteTaskID: UUID? = nil,
        events: [SeedBatchEvent] = [],
        imageIDs: [UUID] = [],
        primaryImageID: UUID? = nil,
        notes: String = "",
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.batchCode = batchCode
        self.speciesID = speciesID
        self.botanicalName = botanicalName
        self.nickname = nickname
        self.commonName = commonName
        self.source = source
        self.collectionDate = collectionDate
        self.acquisitionDate = acquisitionDate
        self.seedYear = seedYear
        self.initialSeedCount = initialSeedCount
        self.viableSeedCount = viableSeedCount ?? initialSeedCount
        self.stratifiedSeedCount = stratifiedSeedCount
        self.sownSeedCount = sownSeedCount
        self.germinatedSeedCount = germinatedSeedCount
        self.survivingSeedlingCount = survivingSeedlingCount
        self.selectedTreeCount = selectedTreeCount
        self.discardedSeedCount = discardedSeedCount
        self.createdTreeIDs = createdTreeIDs
        self.stage = stage
        self.locationID = locationID
        self.soilMixID = soilMixID
        self.containerDescription = containerDescription
        self.treatmentPhases = treatmentPhases
        self.currentTreatmentPhaseIndex = currentTreatmentPhaseIndex
        self.checkIntervalDays = checkIntervalDays
        self.nextCheckTaskID = nextCheckTaskID
        self.treatmentCompleteTaskID = treatmentCompleteTaskID
        self.events = events
        self.imageIDs = imageIDs
        self.primaryImageID = primaryImageID
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// List / header title: nickname if set, otherwise botanical name, otherwise batch code.
    var displayTitle: String {
        let nick = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !nick.isEmpty { return nick }
        let botanical = botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !botanical.isEmpty { return botanical }
        let code = batchCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if !code.isEmpty { return code }
        return "Untitled Batch"
    }

    var currentPhase: SeedBatchTreatmentPhase? {
        guard treatmentPhases.indices.contains(currentTreatmentPhaseIndex) else { return nil }
        return treatmentPhases[currentTreatmentPhaseIndex]
    }

    var orderedEvents: [SeedBatchEvent] {
        events.sorted { $0.date < $1.date }
    }

    // MARK: Success metrics (nil when denominator is zero)

    var germinationRate: Double? {
        guard sownSeedCount > 0 else { return nil }
        return Double(germinatedSeedCount) / Double(sownSeedCount)
    }

    var survivalRate: Double? {
        guard germinatedSeedCount > 0 else { return nil }
        return Double(survivingSeedlingCount) / Double(germinatedSeedCount)
    }

    var seedToSeedlingRate: Double? {
        guard initialSeedCount > 0 else { return nil }
        return Double(survivingSeedlingCount) / Double(initialSeedCount)
    }

    var selectionRate: Double? {
        guard initialSeedCount > 0 else { return nil }
        return Double(selectedTreeCount) / Double(initialSeedCount)
    }

    var seedToTreeRate: Double? {
        guard initialSeedCount > 0 else { return nil }
        return Double(createdTreeIDs.count) / Double(initialSeedCount)
    }

    static func percentLabel(_ rate: Double?) -> String {
        guard let rate else { return "—" }
        return String(format: "%.0f%%", rate * 100)
    }
}

extension SeedBatch: Codable {
    private enum CodingKeys: String, CodingKey {
        case id, batchCode, speciesID, botanicalName, nickname, commonName
        case source, collectionDate, acquisitionDate, seedYear
        case initialSeedCount, viableSeedCount, stratifiedSeedCount, sownSeedCount
        case germinatedSeedCount, survivingSeedlingCount, selectedTreeCount, discardedSeedCount
        case createdTreeIDs, stage, locationID, soilMixID, containerDescription
        case treatmentPhases, currentTreatmentPhaseIndex, checkIntervalDays
        case nextCheckTaskID, treatmentCompleteTaskID, events, imageIDs, primaryImageID
        case notes, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        batchCode = try c.decode(String.self, forKey: .batchCode)
        speciesID = try c.decode(UUID.self, forKey: .speciesID)
        botanicalName = try c.decode(String.self, forKey: .botanicalName)
        nickname = try c.decodeIfPresent(String.self, forKey: .nickname) ?? ""
        commonName = try c.decodeIfPresent(String.self, forKey: .commonName) ?? ""
        source = try c.decodeIfPresent(String.self, forKey: .source) ?? ""
        collectionDate = try c.decodeIfPresent(Date.self, forKey: .collectionDate)
        acquisitionDate = try c.decodeIfPresent(Date.self, forKey: .acquisitionDate)
        seedYear = try c.decode(Int.self, forKey: .seedYear)
        initialSeedCount = try c.decode(Int.self, forKey: .initialSeedCount)
        viableSeedCount = try c.decodeIfPresent(Int.self, forKey: .viableSeedCount) ?? initialSeedCount
        stratifiedSeedCount = try c.decodeIfPresent(Int.self, forKey: .stratifiedSeedCount) ?? 0
        sownSeedCount = try c.decodeIfPresent(Int.self, forKey: .sownSeedCount) ?? 0
        germinatedSeedCount = try c.decodeIfPresent(Int.self, forKey: .germinatedSeedCount) ?? 0
        survivingSeedlingCount = try c.decodeIfPresent(Int.self, forKey: .survivingSeedlingCount) ?? 0
        selectedTreeCount = try c.decodeIfPresent(Int.self, forKey: .selectedTreeCount) ?? 0
        discardedSeedCount = try c.decodeIfPresent(Int.self, forKey: .discardedSeedCount) ?? 0
        createdTreeIDs = try c.decodeIfPresent([UUID].self, forKey: .createdTreeIDs) ?? []
        stage = try c.decodeIfPresent(SeedBatchStage.self, forKey: .stage) ?? .planned
        locationID = try c.decodeIfPresent(UUID.self, forKey: .locationID)
        soilMixID = try c.decodeIfPresent(UUID.self, forKey: .soilMixID)
        containerDescription = try c.decodeIfPresent(String.self, forKey: .containerDescription) ?? ""
        treatmentPhases = try c.decodeIfPresent([SeedBatchTreatmentPhase].self, forKey: .treatmentPhases) ?? []
        currentTreatmentPhaseIndex = try c.decodeIfPresent(Int.self, forKey: .currentTreatmentPhaseIndex) ?? 0
        checkIntervalDays = try c.decodeIfPresent(Int.self, forKey: .checkIntervalDays) ?? 7
        nextCheckTaskID = try c.decodeIfPresent(UUID.self, forKey: .nextCheckTaskID)
        treatmentCompleteTaskID = try c.decodeIfPresent(UUID.self, forKey: .treatmentCompleteTaskID)
        events = try c.decodeIfPresent([SeedBatchEvent].self, forKey: .events) ?? []
        imageIDs = try c.decodeIfPresent([UUID].self, forKey: .imageIDs) ?? []
        primaryImageID = try c.decodeIfPresent(UUID.self, forKey: .primaryImageID)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? createdAt
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(batchCode, forKey: .batchCode)
        try c.encode(speciesID, forKey: .speciesID)
        try c.encode(botanicalName, forKey: .botanicalName)
        try c.encode(nickname, forKey: .nickname)
        try c.encode(commonName, forKey: .commonName)
        try c.encode(source, forKey: .source)
        try c.encodeIfPresent(collectionDate, forKey: .collectionDate)
        try c.encodeIfPresent(acquisitionDate, forKey: .acquisitionDate)
        try c.encode(seedYear, forKey: .seedYear)
        try c.encode(initialSeedCount, forKey: .initialSeedCount)
        try c.encode(viableSeedCount, forKey: .viableSeedCount)
        try c.encode(stratifiedSeedCount, forKey: .stratifiedSeedCount)
        try c.encode(sownSeedCount, forKey: .sownSeedCount)
        try c.encode(germinatedSeedCount, forKey: .germinatedSeedCount)
        try c.encode(survivingSeedlingCount, forKey: .survivingSeedlingCount)
        try c.encode(selectedTreeCount, forKey: .selectedTreeCount)
        try c.encode(discardedSeedCount, forKey: .discardedSeedCount)
        try c.encode(createdTreeIDs, forKey: .createdTreeIDs)
        try c.encode(stage, forKey: .stage)
        try c.encodeIfPresent(locationID, forKey: .locationID)
        try c.encodeIfPresent(soilMixID, forKey: .soilMixID)
        try c.encode(containerDescription, forKey: .containerDescription)
        try c.encode(treatmentPhases, forKey: .treatmentPhases)
        try c.encode(currentTreatmentPhaseIndex, forKey: .currentTreatmentPhaseIndex)
        try c.encode(checkIntervalDays, forKey: .checkIntervalDays)
        try c.encodeIfPresent(nextCheckTaskID, forKey: .nextCheckTaskID)
        try c.encodeIfPresent(treatmentCompleteTaskID, forKey: .treatmentCompleteTaskID)
        try c.encode(events, forKey: .events)
        try c.encode(imageIDs, forKey: .imageIDs)
        try c.encodeIfPresent(primaryImageID, forKey: .primaryImageID)
        try c.encode(notes, forKey: .notes)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(updatedAt, forKey: .updatedAt)
    }
}
