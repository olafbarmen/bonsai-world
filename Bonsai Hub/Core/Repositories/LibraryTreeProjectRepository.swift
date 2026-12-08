//
//  LibraryTreeProjectRepository.swift
//  Bonsai World
//

import Foundation
import Observation
import OSLog

struct LibraryProjectsFile: Codable, Hashable, Sendable {
    var schemaVersion: Int
    var projects: [TreeProject]

    init(schemaVersion: Int = 1, projects: [TreeProject] = []) {
        self.schemaVersion = schemaVersion
        self.projects = projects
    }
}

enum LibraryTreeProjectRepositoryError: Error, LocalizedError, Sendable {
    case encodeFailed
    case writeFailed(String)
    case unreadableExisting

    var errorDescription: String? {
        switch self {
        case .encodeFailed:
            return "The Projects catalog could not be encoded."
        case .writeFailed(let detail):
            return "The Projects catalog could not be saved (\(detail))."
        case .unreadableExisting:
            return "Projects.json exists but could not be read — refused to replace it with an empty catalog."
        }
    }
}

@Observable
@MainActor
final class LibraryTreeProjectRepository: TreeProjectRepository {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "BonsaiWorld",
        category: "ProjectsCatalog"
    )

    private let storage: StorageService
    private var projects: [TreeProject] = []
    private var didLoad = false
    /// When the on-disk file exists but cannot be decoded, refuse empty in-memory rewrites.
    private var loadBlockedByUnreadableFile = false

    init(storage: StorageService) {
        self.storage = storage
    }

    /// Creates an empty `Database/Projects.json` when the open library has none yet.
    func ensureCatalogFileExists() {
        guard !storage.packageFileExists(relativePath: LibraryPackageLayout.projectsFileName) else {
            return
        }
        do {
            try persistEmptyEnvelope()
            Self.logger.info("Seeded empty Projects.json")
        } catch {
            Self.logger.error(
                "Could not seed Projects.json: \(error.localizedDescription, privacy: .public)"
            )
        }
    }

    func getAllProjects() -> [TreeProject] {
        ensureLoaded()
        return projects
    }

    func getProject(id: UUID) -> TreeProject? {
        ensureLoaded()
        return projects.first { $0.id == id }
    }

    @discardableResult
    func createProject(_ project: TreeProject) throws -> TreeProject {
        ensureLoaded()
        try throwIfLoadBlocked()
        guard !projects.contains(where: { $0.id == project.id }) else {
            throw TreeProjectRepositoryError.duplicateID(project.id)
        }
        projects.append(project)
        try persist()
        return project
    }

    @discardableResult
    func updateProject(_ project: TreeProject) throws -> TreeProject {
        ensureLoaded()
        try throwIfLoadBlocked()
        guard let index = projects.firstIndex(where: { $0.id == project.id }) else {
            throw TreeProjectRepositoryError.notFound(project.id)
        }
        projects[index] = project
        try persist()
        return project
    }

    func deleteProject(id: UUID) throws {
        ensureLoaded()
        try throwIfLoadBlocked()
        guard projects.contains(where: { $0.id == id }) else {
            throw TreeProjectRepositoryError.notFound(id)
        }
        projects.removeAll { $0.id == id }
        try persist()
    }

    private func throwIfLoadBlocked() throws {
        if loadBlockedByUnreadableFile {
            throw LibraryTreeProjectRepositoryError.unreadableExisting
        }
    }

    private func ensureLoaded() {
        guard !didLoad else { return }
        didLoad = true
        loadBlockedByUnreadableFile = false

        let relative = LibraryPackageLayout.projectsFileName
        guard storage.packageFileExists(relativePath: relative) else {
            projects = []
            return
        }

        let data: Data?
        do {
            data = try storage.loadPackageFile(relativePath: relative)
        } catch {
            Self.logger.error(
                "Projects.json load failed: \(error.localizedDescription, privacy: .public)"
            )
            loadBlockedByUnreadableFile = true
            projects = []
            return
        }

        guard let data, !data.isEmpty else {
            // Exists but dataless / not downloaded — do not treat as empty catalog.
            loadBlockedByUnreadableFile = true
            projects = []
            return
        }

        if let file = Self.decodeProjectsFile(from: data) {
            projects = file.projects
        } else {
            Self.logger.error("Projects.json could not be decoded — blocking empty overwrite")
            loadBlockedByUnreadableFile = true
            projects = []
        }
    }

    private static func decodeProjectsFile(from data: Data) -> LibraryProjectsFile? {
        if let file = try? JSONDecoder().decode(LibraryProjectsFile.self, from: data) {
            return file
        }
        let iso = JSONDecoder()
        iso.dateDecodingStrategy = .iso8601
        return try? iso.decode(LibraryProjectsFile.self, from: data)
    }

    private func persist() throws {
        try LibraryCatalogDisk.refuseIfExistingUnreadable(
            storage: storage,
            relativePath: LibraryPackageLayout.projectsFileName,
            as: LibraryProjectsFile.self
        )
        do {
            try storage.beginLibraryCatalogWrite()
        } catch {
            throw LibraryTreeProjectRepositoryError.writeFailed(error.localizedDescription)
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let file = LibraryProjectsFile(projects: projects)
        let data: Data
        do {
            data = try encoder.encode(file)
        } catch {
            throw LibraryTreeProjectRepositoryError.encodeFailed
        }
        do {
            try storage.savePackageFile(
                relativePath: LibraryPackageLayout.projectsFileName,
                data: data
            )
        } catch {
            throw LibraryTreeProjectRepositoryError.writeFailed(error.localizedDescription)
        }
        Self.logger.info(
            "Saved Projects.json (\(self.projects.count, privacy: .public) projects)"
        )
    }

    private func persistEmptyEnvelope() throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(LibraryProjectsFile())
        try storage.savePackageFile(
            relativePath: LibraryPackageLayout.projectsFileName,
            data: data,
            allowEmptyOverwrite: true
        )
    }
}
