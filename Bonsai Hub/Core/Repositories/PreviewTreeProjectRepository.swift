//
//  PreviewTreeProjectRepository.swift
//  Bonsai World
//

import Foundation
import Observation

@Observable
@MainActor
final class PreviewTreeProjectRepository: TreeProjectRepository {
    private var projects: [TreeProject] = []

    func getAllProjects() -> [TreeProject] { projects }

    func getProject(id: UUID) -> TreeProject? {
        projects.first { $0.id == id }
    }

    @discardableResult
    func createProject(_ project: TreeProject) throws -> TreeProject {
        guard !projects.contains(where: { $0.id == project.id }) else {
            throw TreeProjectRepositoryError.duplicateID(project.id)
        }
        projects.append(project)
        return project
    }

    @discardableResult
    func updateProject(_ project: TreeProject) throws -> TreeProject {
        guard let index = projects.firstIndex(where: { $0.id == project.id }) else {
            throw TreeProjectRepositoryError.notFound(project.id)
        }
        projects[index] = project
        return project
    }

    func deleteProject(id: UUID) throws {
        guard projects.contains(where: { $0.id == id }) else {
            throw TreeProjectRepositoryError.notFound(id)
        }
        projects.removeAll { $0.id == id }
    }
}
