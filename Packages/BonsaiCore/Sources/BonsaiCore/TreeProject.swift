//
//  TreeProject.swift
//  BonsaiCore
//
//  Design / copy / forest projects — plan over one or more Trees.
//  Distinct from NurseryPropagationProject (cuttings / air layers).
//

import Foundation

/// Active work, completed Move to Tree, or discarded.
enum TreeProjectStatus: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case active
    case finished
    case discarded

    var id: Self { self }

    var title: String {
        switch self {
        case .active: "Active"
        case .finished: "Finished"
        case .discarded: "Discarded"
        }
    }
}

/// Composition purpose for a Project (not Style, not grafting).
/// Design-locked: Reference · Forest · Kabudachi / Multitrunk · Tanuki.
enum TreeProjectPurpose: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case reference
    case forest
    case kabudachiMultitrunk
    case tanuki

    var id: Self { self }

    var title: String {
        switch self {
        case .reference: "Reference"
        case .forest: "Forest"
        case .kabudachiMultitrunk: "Kabudachi / Multitrunk"
        case .tanuki: "Tanuki"
        }
    }
}

/// Planned or completed project plan step (CF1).
enum TreeProjectPlanStepStatus: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case planned
    case done

    var id: Self { self }

    var title: String {
        switch self {
        case .planned: "Planned"
        case .done: "Done"
        }
    }
}

/// Season label for a plan step (CD1).
enum TreeProjectPlanSeason: String, Codable, Hashable, Sendable, CaseIterable, Identifiable {
    case spring
    case summer
    case autumn
    case winter

    var id: Self { self }

    var title: String {
        switch self {
        case .spring: "Spring"
        case .summer: "Summer"
        case .autumn: "Autumn"
        case .winter: "Winter"
        }
    }

    /// Suggested calendar day when only season + year is set (Spring → 31 Mar).
    var suggestedMonthDay: (month: Int, day: Int) {
        switch self {
        case .spring: (3, 31)
        case .summer: (6, 30)
        case .autumn: (9, 30)
        case .winter: (12, 31)
        }
    }
}

/// One dated step in a Project plan (CC2 / CD1 / CF1).
struct TreeProjectPlanStep: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    /// Short headline for the step.
    var title: String
    /// Optional longer description.
    var notes: String
    var season: TreeProjectPlanSeason?
    var year: Int?
    /// Optional exact date (e.g. 31.3.2027).
    var dueDate: Date?
    var status: TreeProjectPlanStepStatus
    /// Optional CareTask link (CH3 — Add to Tasks when wanted).
    var taskID: UUID?
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        title: String = "",
        notes: String = "",
        season: TreeProjectPlanSeason? = nil,
        year: Int? = nil,
        dueDate: Date? = nil,
        status: TreeProjectPlanStepStatus = .planned,
        taskID: UUID? = nil,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.season = season
        self.year = year
        self.dueDate = dueDate
        self.status = status
        self.taskID = taskID
        self.sortOrder = sortOrder
    }

    enum CodingKeys: String, CodingKey {
        case id, title, notes, season, year, dueDate, status, taskID, sortOrder
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        season = try c.decodeIfPresent(TreeProjectPlanSeason.self, forKey: .season)
        year = try c.decodeIfPresent(Int.self, forKey: .year)
        dueDate = try c.decodeIfPresent(Date.self, forKey: .dueDate)
        status = try c.decodeIfPresent(TreeProjectPlanStepStatus.self, forKey: .status) ?? .planned
        taskID = try c.decodeIfPresent(UUID.self, forKey: .taskID)
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
    }

    /// Date used for timeline ordering — exact date, else season+year suggestion.
    var timelineDate: Date? {
        if let dueDate { return dueDate }
        guard let season, let year else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = season.suggestedMonthDay.month
        components.day = season.suggestedMonthDay.day
        return Calendar.current.date(from: components)
    }

    var seasonYearLabel: String {
        if let season, let year {
            return "\(season.title) \(year)"
        }
        if let year {
            return "\(year)"
        }
        if let season {
            return season.title
        }
        return ""
    }
}

/// A Project with a PRJ- code, optional botanical target, and linked Trees.
struct TreeProject: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    /// Immutable once allocated — `PRJ-GEN-SPE[-CUL]-YYYY-NNN`.
    var projectCode: String
    var title: String
    var status: TreeProjectStatus
    /// Goal / approach text.
    var goalNotes: String
    /// Composition purpose (Reference / Forest / Kabudachi / Tanuki). Optional on older files.
    var purpose: TreeProjectPurpose?
    /// Mini-Shaping — target style (Reference Data).
    var styleID: UUID?
    /// Legacy free-text plan — kept for older files; prefer ``planSteps``.
    var shapingPlan: String
    /// Dated project plan steps (CC2).
    var planSteps: [TreeProjectPlanStep]
    var genusID: UUID?
    var speciesID: UUID?
    var cultivarID: UUID?
    /// Linked Trees (My Trees or Former after merge).
    var treeIDs: [UUID]
    /// Inspiration / reference photos — hero on the project; do **not** move to Tree.
    var inspirationImageIDs: [UUID]
    /// Photos of the project / tree work — **do** move to Tree on Finish.
    var imageIDs: [UUID]
    /// Tree created or kept when the project finished via Move to Tree.
    var resultTreeID: UUID?
    var createdDate: Date
    var modifiedDate: Date
    var finishedDate: Date?
    var discardedDate: Date?

    init(
        id: UUID = UUID(),
        projectCode: String = "",
        title: String = "",
        status: TreeProjectStatus = .active,
        goalNotes: String = "",
        purpose: TreeProjectPurpose? = nil,
        styleID: UUID? = nil,
        shapingPlan: String = "",
        planSteps: [TreeProjectPlanStep] = [],
        genusID: UUID? = nil,
        speciesID: UUID? = nil,
        cultivarID: UUID? = nil,
        treeIDs: [UUID] = [],
        inspirationImageIDs: [UUID] = [],
        imageIDs: [UUID] = [],
        resultTreeID: UUID? = nil,
        createdDate: Date = .now,
        modifiedDate: Date = .now,
        finishedDate: Date? = nil,
        discardedDate: Date? = nil
    ) {
        self.id = id
        self.projectCode = projectCode
        self.title = title
        self.status = status
        self.goalNotes = goalNotes
        self.purpose = purpose
        self.styleID = styleID
        self.shapingPlan = shapingPlan
        self.planSteps = planSteps
        self.genusID = genusID
        self.speciesID = speciesID
        self.cultivarID = cultivarID
        self.treeIDs = treeIDs
        self.inspirationImageIDs = inspirationImageIDs
        self.imageIDs = imageIDs
        self.resultTreeID = resultTreeID
        self.createdDate = createdDate
        self.modifiedDate = modifiedDate
        self.finishedDate = finishedDate
        self.discardedDate = discardedDate
    }

    /// List / hero: inspiration first, then project photos.
    var heroImageID: UUID? {
        inspirationImageIDs.first ?? imageIDs.first
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let code = projectCode.trimmingCharacters(in: .whitespacesAndNewlines)
        return code.isEmpty ? "Untitled Project" : code
    }

    var canMoveToTree: Bool {
        status == .active && !treeIDs.isEmpty
    }

    /// Ordered steps for display / timeline.
    var orderedPlanSteps: [TreeProjectPlanStep] {
        planSteps.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            let lhs = $0.timelineDate ?? .distantFuture
            let rhs = $1.timelineDate ?? .distantFuture
            return lhs < rhs
        }
    }

    /// Plain-text summary of steps for Move to Tree notes.
    var planStepsSummary: String {
        let lines = orderedPlanSteps.enumerated().flatMap { index, step -> [String] in
            var line = "\(index + 1). \(step.title)"
            let when = step.seasonYearLabel
            if !when.isEmpty { line += " — \(when)" }
            if let due = step.dueDate {
                let formatted = due.formatted(date: .numeric, time: .omitted)
                line += " (\(formatted))"
            }
            if step.status == .done { line += " [Done]" }
            let detail = step.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if detail.isEmpty { return [line] }
            return [line, "   \(detail)"]
        }
        return lines.joined(separator: "\n")
    }

    enum CodingKeys: String, CodingKey {
        case id, projectCode, title, status, goalNotes, purpose
        case styleID, shapingPlan, planSteps
        case genusID, speciesID, cultivarID, treeIDs
        case inspirationImageIDs, imageIDs
        case primaryImageID // legacy — ignored after decode
        case resultTreeID, createdDate, modifiedDate, finishedDate, discardedDate
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        projectCode = try c.decodeIfPresent(String.self, forKey: .projectCode) ?? ""
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        status = try c.decodeIfPresent(TreeProjectStatus.self, forKey: .status) ?? .active
        goalNotes = try c.decodeIfPresent(String.self, forKey: .goalNotes) ?? ""
        purpose = try c.decodeIfPresent(TreeProjectPurpose.self, forKey: .purpose)
        styleID = try c.decodeIfPresent(UUID.self, forKey: .styleID)
        shapingPlan = try c.decodeIfPresent(String.self, forKey: .shapingPlan) ?? ""
        planSteps = try c.decodeIfPresent([TreeProjectPlanStep].self, forKey: .planSteps) ?? []
        // Migrate legacy free-text plan into a first step when steps are empty.
        if planSteps.isEmpty {
            let legacy = shapingPlan.trimmingCharacters(in: .whitespacesAndNewlines)
            if !legacy.isEmpty {
                planSteps = [
                    TreeProjectPlanStep(title: legacy, sortOrder: 0)
                ]
            }
        }
        genusID = try c.decodeIfPresent(UUID.self, forKey: .genusID)
        speciesID = try c.decodeIfPresent(UUID.self, forKey: .speciesID)
        cultivarID = try c.decodeIfPresent(UUID.self, forKey: .cultivarID)
        treeIDs = try c.decodeIfPresent([UUID].self, forKey: .treeIDs) ?? []
        inspirationImageIDs = try c.decodeIfPresent([UUID].self, forKey: .inspirationImageIDs) ?? []
        imageIDs = try c.decodeIfPresent([UUID].self, forKey: .imageIDs) ?? []
        if inspirationImageIDs.isEmpty,
           let legacyPrimary = try c.decodeIfPresent(UUID.self, forKey: .primaryImageID) {
            inspirationImageIDs = [legacyPrimary]
            imageIDs.removeAll { $0 == legacyPrimary }
        }
        resultTreeID = try c.decodeIfPresent(UUID.self, forKey: .resultTreeID)
        createdDate = try c.decodeIfPresent(Date.self, forKey: .createdDate) ?? .now
        modifiedDate = try c.decodeIfPresent(Date.self, forKey: .modifiedDate) ?? createdDate
        finishedDate = try c.decodeIfPresent(Date.self, forKey: .finishedDate)
        discardedDate = try c.decodeIfPresent(Date.self, forKey: .discardedDate)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(projectCode, forKey: .projectCode)
        try c.encode(title, forKey: .title)
        try c.encode(status, forKey: .status)
        try c.encode(goalNotes, forKey: .goalNotes)
        try c.encodeIfPresent(purpose, forKey: .purpose)
        try c.encodeIfPresent(styleID, forKey: .styleID)
        try c.encode(shapingPlan, forKey: .shapingPlan)
        try c.encode(planSteps, forKey: .planSteps)
        try c.encodeIfPresent(genusID, forKey: .genusID)
        try c.encodeIfPresent(speciesID, forKey: .speciesID)
        try c.encodeIfPresent(cultivarID, forKey: .cultivarID)
        try c.encode(treeIDs, forKey: .treeIDs)
        try c.encode(inspirationImageIDs, forKey: .inspirationImageIDs)
        try c.encode(imageIDs, forKey: .imageIDs)
        try c.encodeIfPresent(resultTreeID, forKey: .resultTreeID)
        try c.encode(createdDate, forKey: .createdDate)
        try c.encode(modifiedDate, forKey: .modifiedDate)
        try c.encodeIfPresent(finishedDate, forKey: .finishedDate)
        try c.encodeIfPresent(discardedDate, forKey: .discardedDate)
    }
}
