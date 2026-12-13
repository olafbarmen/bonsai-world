//
//  PreviewGreenhouseRepository.swift
//  Bonsai World
//

import Foundation
import Observation

@Observable
@MainActor
final class PreviewGreenhouseRepository: GreenhouseRepository {
    private var greenhouses: [Greenhouse]

    init(greenhouses: [Greenhouse] = []) {
        self.greenhouses = greenhouses
    }

    func getAllGreenhouses() -> [Greenhouse] { greenhouses }

    func getGreenhouse(id: UUID) -> Greenhouse? {
        greenhouses.first { $0.id == id }
    }

    @discardableResult
    func createGreenhouse(_ greenhouse: Greenhouse) throws -> Greenhouse {
        guard !greenhouses.contains(where: { $0.id == greenhouse.id }) else {
            throw GreenhouseRepositoryError.invalidGreenhouse("A greenhouse with this id already exists.")
        }
        greenhouses.append(greenhouse)
        return greenhouse
    }

    @discardableResult
    func updateGreenhouse(_ greenhouse: Greenhouse) throws -> Greenhouse {
        guard let index = greenhouses.firstIndex(where: { $0.id == greenhouse.id }) else {
            throw GreenhouseRepositoryError.notFound(greenhouse.id)
        }
        greenhouses[index] = greenhouse
        return greenhouse
    }

    func deleteGreenhouse(id: UUID) throws {
        guard greenhouses.contains(where: { $0.id == id }) else {
            throw GreenhouseRepositoryError.notFound(id)
        }
        greenhouses.removeAll { $0.id == id }
    }
}
