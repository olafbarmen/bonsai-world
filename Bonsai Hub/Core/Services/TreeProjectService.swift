//
//  TreeProjectService.swift
//  Bonsai World
//
//  Projects — link Trees, allocate PRJ- codes, Move to Tree / discard.
//

import Foundation
import Observation

enum TreeProjectServiceError: Error, LocalizedError, Sendable {
    case notFound
    case notActive
    case noLinkedTrees
    case speciesRequired
    case mergeMethodMissing
    case invalid(String)

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Project not found."
        case .notActive:
            return "Only Active projects can be finished or discarded."
        case .noLinkedTrees:
            return "Link at least one tree before Move to Tree."
        case .speciesRequired:
            return "Set genus and species on the project (or linked trees) for a PRJ code."
        case .mergeMethodMissing:
            return "Disposal method “Merged to new tree” is missing from Reference Data."
        case .invalid(let detail):
            return detail
        }
    }
}

@Observable
@MainActor
final class TreeProjectService {
    private let repository: TreeProjectRepository
    private let treeService: TreeService
    private let referenceData: ReferenceDataService

    private(set) var projects: [TreeProject] = []

    @ObservationIgnored weak var cloudSyncApplier: MacLibraryCloudSyncApplier?
    @ObservationIgnored private var isApplyingCloudKit = false

    init(
        repository: TreeProjectRepository,
        treeService: TreeService,
        referenceData: ReferenceDataService
    ) {
        self.repository = repository
        self.treeService = treeService
        self.referenceData = referenceData
        prepareDiskCatalogIfNeeded()
        reload()
    }

    /// Seeds `Projects.json` when the live library repo is attached (no-op for Preview).
    func prepareDiskCatalogIfNeeded() {
        (repository as? LibraryTreeProjectRepository)?.ensureCatalogFileExists()
    }

    func reload() {
        prepareDiskCatalogIfNeeded()
        projects = repository.getAllProjects()
            .sorted { $0.modifiedDate > $1.modifiedDate }
    }

    func project(id: UUID) -> TreeProject? {
        repository.getProject(id: id)
    }

    func projects(status: TreeProjectStatus) -> [TreeProject] {
        projects.filter { $0.status == status }
    }

    @discardableResult
    func createProject(
        title: String,
        goalNotes: String = "",
        purpose: TreeProjectPurpose? = nil,
        styleID: UUID? = nil,
        genusID: UUID? = nil,
        speciesID: UUID? = nil,
        cultivarID: UUID? = nil,
        treeIDs: [UUID] = []
    ) throws -> TreeProject {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        var project = TreeProject(
            title: trimmedTitle,
            goalNotes: goalNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            purpose: purpose,
            styleID: styleID,
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: cultivarID,
            treeIDs: treeIDs
        )
        if let code = try allocateCodeIfPossible(for: project) {
            project.projectCode = code
        }
        let created = try repository.createProject(project)
        reload()
        noteCloudKitChange(id: created.id)
        let label = created.title.isEmpty ? (created.projectCode.isEmpty ? "Project" : created.projectCode) : created.title
        LibraryActivityStore.shared.record(
            title: "New project “\(label)”",
            relatedTreeIDs: created.treeIDs
        )
        return created
    }

    @discardableResult
    func updateProject(_ project: TreeProject) throws -> TreeProject {
        var updated = project
        updated.modifiedDate = .now
        if updated.projectCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           let code = try allocateCodeIfPossible(for: updated) {
            updated.projectCode = code
        }
        let saved = try repository.updateProject(updated)
        reload()
        noteCloudKitChange(id: saved.id)
        return saved
    }

    func deleteProject(id: UUID) throws {
        let label = projects.first(where: { $0.id == id }).map { project in
            project.title.isEmpty ? (project.projectCode.isEmpty ? "Project" : project.projectCode) : project.title
        }
        try repository.deleteProject(id: id)
        reload()
        noteCloudKitChange(id: id, deleted: true)
        if let label {
            LibraryActivityStore.shared.record(title: "Deleted project “\(label)”")
        }
    }

    /// Merges Tree Projects from CloudKit (last write wins on `modifiedDate`). Does not re-enqueue.
    func applyRemoteTreeProjects(upserts: [TreeProject], deletedIDs: [UUID]) {
        isApplyingCloudKit = true
        defer {
            isApplyingCloudKit = false
            reload()
        }
        for id in deletedIDs {
            try? repository.deleteProject(id: id)
        }
        for remote in upserts {
            if let local = repository.getProject(id: remote.id) {
                guard remote.modifiedDate >= local.modifiedDate else { continue }
                var comparable = remote
                comparable.modifiedDate = local.modifiedDate
                if comparable == local { continue }
                _ = try? repository.updateProject(remote)
            } else {
                _ = try? repository.createProject(remote)
            }
        }
    }

    private func noteCloudKitChange(id: UUID, deleted: Bool = false) {
        guard !isApplyingCloudKit else { return }
        cloudSyncApplier?.noteLocalTreeProject(id: id, deleted: deleted)
    }

    @discardableResult
    func linkTree(projectID: UUID, treeID: UUID) throws -> TreeProject {
        guard var project = repository.getProject(id: projectID) else {
            throw TreeProjectServiceError.notFound
        }
        guard project.status == .active else {
            throw TreeProjectServiceError.notActive
        }
        if !project.treeIDs.contains(treeID) {
            project.treeIDs.append(treeID)
        }
        var tree = try requireTree(treeID)
        if !tree.projectIDs.contains(projectID) {
            tree.projectIDs.append(projectID)
            _ = try treeService.updateTree(tree)
        }
        // Project style mirrors Tree when the project has none yet.
        if project.styleID == nil, let treeStyle = tree.styleID {
            project.styleID = treeStyle
        }
        if project.genusID == nil { project.genusID = tree.genusID }
        if project.speciesID == nil { project.speciesID = tree.speciesID }
        if project.cultivarID == nil { project.cultivarID = tree.cultivarID }
        return try updateProject(project)
    }

    @discardableResult
    func unlinkTree(projectID: UUID, treeID: UUID) throws -> TreeProject {
        guard var project = repository.getProject(id: projectID) else {
            throw TreeProjectServiceError.notFound
        }
        guard project.status == .active else {
            throw TreeProjectServiceError.notActive
        }
        project.treeIDs.removeAll { $0 == treeID }
        if var tree = treeService.getTree(id: treeID) {
            tree.projectIDs.removeAll { $0 == projectID }
            _ = try treeService.updateTree(tree)
        }
        return try updateProject(project)
    }

    @discardableResult
    func discardProject(id: UUID) throws -> TreeProject {
        guard var project = repository.getProject(id: id) else {
            throw TreeProjectServiceError.notFound
        }
        guard project.status == .active else {
            throw TreeProjectServiceError.notActive
        }
        project.status = .discarded
        project.discardedDate = .now
        return try updateProject(project)
    }

    /// Move to Tree — one linked tree keeps its name; several become a new Tree (BA1).
    @discardableResult
    func moveToTree(id: UUID) throws -> Tree {
        guard var project = repository.getProject(id: id) else {
            throw TreeProjectServiceError.notFound
        }
        guard project.status == .active else {
            throw TreeProjectServiceError.notActive
        }
        guard !project.treeIDs.isEmpty else {
            throw TreeProjectServiceError.noLinkedTrees
        }

        let linked = project.treeIDs.compactMap { treeService.getTree(id: $0) }
        guard !linked.isEmpty else {
            throw TreeProjectServiceError.noLinkedTrees
        }

        let result: Tree
        if linked.count == 1, let only = linked.first {
            result = try finishSingleTreeProject(project: &project, tree: only)
        } else {
            result = try finishMergeProject(project: &project, sources: linked)
        }

        project.status = .finished
        project.finishedDate = .now
        project.resultTreeID = result.id
        if !result.projectIDs.contains(project.id) {
            var stamped = result
            if !stamped.projectIDs.contains(project.id) {
                stamped.projectIDs.append(project.id)
                _ = try treeService.updateTree(stamped)
            }
        }
        _ = try updateProject(project)
        return treeService.getTree(id: result.id) ?? result
    }

    // MARK: - Private

    private func finishSingleTreeProject(project: inout TreeProject, tree: Tree) throws -> Tree {
        var updated = tree
        if !updated.projectIDs.contains(project.id) {
            updated.projectIDs.append(project.id)
        }
        // Project photos follow; inspiration stays on the project only.
        var seen = Set(updated.imageIDs)
        for id in project.imageIDs where seen.insert(id).inserted {
            updated.imageIDs.append(id)
        }
        if updated.primaryImageID == nil {
            updated.primaryImageID = project.imageIDs.first ?? updated.imageIDs.first
        }
        if updated.styleID == nil {
            updated.styleID = project.styleID
        }
        let plan = project.planStepsSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let legacy = project.shapingPlan.trimmingCharacters(in: .whitespacesAndNewlines)
        let planBlock: String = {
            if !plan.isEmpty { return "Project plan:\n\(plan)" }
            if !legacy.isEmpty { return "Project shaping plan:\n\(legacy)" }
            return ""
        }()
        if !planBlock.isEmpty {
            if updated.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                updated.notes = planBlock
            } else if !updated.notes.contains(planBlock) {
                updated.notes += "\n\n" + planBlock
            }
        }
        let note = "Finished project \(project.displayTitle)"
            + (project.projectCode.isEmpty ? "" : " (\(project.projectCode))")
            + "."
        if updated.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            updated.notes = note
        } else if !updated.notes.contains(note) {
            updated.notes += "\n\n" + note
        }
        return try treeService.updateTree(updated)
    }

    private func finishMergeProject(project: inout TreeProject, sources: [Tree]) throws -> Tree {
        let botanical = resolveBotanical(project: project, sources: sources)
        guard let genusID = botanical.genusID,
              let speciesID = botanical.speciesID,
              let genusName = botanical.genusName,
              let speciesName = botanical.speciesName
        else {
            throw TreeProjectServiceError.speciesRequired
        }

        var code = project.projectCode.trimmingCharacters(in: .whitespacesAndNewlines)
        if code.isEmpty {
            code = ProjectCodeService.nextCode(
                genusName: genusName,
                speciesName: speciesName,
                cultivarName: botanical.cultivarName,
                existing: projects
            )
            guard !code.isEmpty else {
                throw TreeProjectServiceError.speciesRequired
            }
            project.projectCode = code
        }

        let mergeMethodID = try mergedDisposalMethodID()
        let sourceNames = sources.map(\.bonsaiName).filter { !$0.isEmpty }
        let historySummary = sources.map { source in
            var line = "• \(source.bonsaiName)"
            let botanical = source.botanicalName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !botanical.isEmpty { line += " — \(botanical)" }
            let notes = source.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if !notes.isEmpty { line += "\n  \(notes)" }
            let known = source.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
            if !known.isEmpty { line += "\n  History: \(known)" }
            return line
        }.joined(separator: "\n")

        // Project photos follow; inspiration images stay on the project.
        var imageIDs = sources.flatMap(\.imageIDs)
        imageIDs.append(contentsOf: project.imageIDs)
        var seen = Set<UUID>()
        imageIDs = imageIDs.filter { seen.insert($0).inserted }
        let primary = sources.compactMap(\.primaryImageID).first
            ?? project.imageIDs.first
            ?? imageIDs.first

        let now = Date.now
        let locationID = sources.map(\.locationID).first
            ?? sources.compactMap(\.homeLocationID).first
        guard let locationID else {
            throw TreeProjectServiceError.invalid("Linked trees need a location before merge.")
        }
        var mergeNotes = "Merged project \(project.displayTitle) (\(code)). Sources: \(sourceNames.joined(separator: ", "))."
        let plan = project.planStepsSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        let legacy = project.shapingPlan.trimmingCharacters(in: .whitespacesAndNewlines)
        if !plan.isEmpty {
            mergeNotes += "\n\nProject plan:\n\(plan)"
        } else if !legacy.isEmpty {
            mergeNotes += "\n\nProject shaping plan:\n\(legacy)"
        }
        var draft = Tree(
            botanicalName: TreeNamingService.makeBotanicalName(
                genus: genusName,
                species: speciesName,
                cultivar: botanical.cultivarName
            ),
            bonsaiName: code,
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: botanical.cultivarID,
            styleID: project.styleID ?? sources.compactMap(\.styleID).first,
            locationID: locationID,
            homeLocationID: sources.compactMap(\.homeLocationID).first ?? locationID,
            winterLocationID: sources.compactMap(\.winterLocationID).first,
            propagation: sources.first?.propagation,
            acquisitionDate: sources.compactMap(\.acquisitionDate).min() ?? now,
            acquisitionNotes: "Created from project \(code).",
            notes: mergeNotes,
            knownHistory: "Merged from:\n\(historySummary)",
            primaryImageID: primary,
            imageIDs: imageIDs,
            projectIDs: [project.id],
            createdDate: now,
            modifiedDate: now
        )
        draft.syncStandingLocationFromPlacement()

        let created = try treeService.createTree(draft, joiningCollectionIDs: [])

        for source in sources {
            var former = source
            former.disposalMethodID = mergeMethodID
            former.disposalDate = now
            former.disposalPartyName = code
            let mergeNote = "Merged to new tree \(code)."
            if former.disposalNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                former.disposalNotes = mergeNote
            } else {
                former.disposalNotes += "\n" + mergeNote
            }
            if !former.projectIDs.contains(project.id) {
                former.projectIDs.append(project.id)
            }
            _ = try treeService.updateTree(former)
        }

        return created
    }

    private func allocateCodeIfPossible(for project: TreeProject) throws -> String? {
        let botanical = resolveBotanical(project: project, sources: project.treeIDs.compactMap {
            treeService.getTree(id: $0)
        })
        guard let genusName = botanical.genusName,
              let speciesName = botanical.speciesName,
              !genusName.isEmpty,
              !speciesName.isEmpty
        else { return nil }
        return ProjectCodeService.nextCode(
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: botanical.cultivarName,
            existing: projects.filter { $0.id != project.id } + (project.projectCode.isEmpty ? [] : [project])
        )
    }

    private struct BotanicalResolution {
        var genusID: UUID?
        var speciesID: UUID?
        var cultivarID: UUID?
        var genusName: String?
        var speciesName: String?
        var cultivarName: String?
    }

    private func resolveBotanical(project: TreeProject, sources: [Tree]) -> BotanicalResolution {
        let genusID = project.genusID ?? sources.compactMap(\.genusID).first
        let speciesID = project.speciesID ?? sources.compactMap(\.speciesID).first
        let cultivarID = project.cultivarID ?? sources.compactMap(\.cultivarID).first
        let genusName = genusID.flatMap { referenceData.genus(id: $0)?.name }
        let species = speciesID.flatMap { referenceData.species(id: $0) }
        let speciesName = species.map { $0.epithet.isEmpty ? $0.name : $0.epithet }
        let cultivarName = cultivarID.flatMap { referenceData.cultivar(id: $0)?.name }
        return BotanicalResolution(
            genusID: genusID,
            speciesID: speciesID,
            cultivarID: cultivarID,
            genusName: genusName,
            speciesName: speciesName,
            cultivarName: cultivarName
        )
    }

    private func mergedDisposalMethodID() throws -> UUID {
        if let match = referenceData.disposalMethods.first(where: {
            $0.outcome == .merged
                || $0.name.caseInsensitiveCompare("Merged to new tree") == .orderedSame
        }) {
            return match.id
        }
        throw TreeProjectServiceError.mergeMethodMissing
    }

    private func requireTree(_ id: UUID) throws -> Tree {
        guard let tree = treeService.getTree(id: id) else {
            throw TreeProjectServiceError.invalid("Tree not found.")
        }
        return tree
    }
}
