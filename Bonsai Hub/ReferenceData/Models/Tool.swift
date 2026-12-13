//
//  Tool.swift
//  Bonsai World
//
//  Reference Data — Inventory Preparation — tool types under a main group.
//  No quantities. Brand is a separate catalog (ToolBrand).
//

import Foundation

struct Tool: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    /// Parent ``ToolGroup`` — main category.
    var groupID: UUID?
    /// Comma-separated alternate names for search (e.g. "Dremel, burrs").
    var searchAliases: String
    var sortOrder: Int
    var isActive: Bool

    init(
        id: UUID = UUID(),
        name: String,
        groupID: UUID? = nil,
        searchAliases: String = "",
        sortOrder: Int,
        isActive: Bool = true
    ) {
        self.id = id
        self.name = name
        self.groupID = groupID
        self.searchAliases = searchAliases
        self.sortOrder = sortOrder
        self.isActive = isActive
    }

    enum CodingKeys: String, CodingKey {
        case id, name, groupID, searchAliases, sortOrder, isActive
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        groupID = try c.decodeIfPresent(UUID.self, forKey: .groupID)
        searchAliases = try c.decodeIfPresent(String.self, forKey: .searchAliases) ?? ""
        sortOrder = try c.decodeIfPresent(Int.self, forKey: .sortOrder) ?? 0
        isActive = try c.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encodeIfPresent(groupID, forKey: .groupID)
        try c.encode(searchAliases, forKey: .searchAliases)
        try c.encode(sortOrder, forKey: .sortOrder)
        try c.encode(isActive, forKey: .isActive)
    }

    var aliasList: [String] {
        searchAliases
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

extension Tool {
    static func mapRecords(_ items: [Tool], groups: [ToolGroup] = []) -> [ReferenceDataRecord] {
        let groupName = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.name) })
        return items
            .map {
                ReferenceDataRecord(
                    id: $0.id,
                    name: $0.name,
                    sortOrder: $0.sortOrder,
                    isActive: $0.isActive,
                    subtitle: $0.groupID.flatMap { groupName[$0] },
                    parentID: $0.groupID
                )
            }
            .sorted {
                let left = $0.subtitle ?? ""
                let right = $1.subtitle ?? ""
                if left != right {
                    return left.localizedStandardCompare(right) == .orderedAscending
                }
                return $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
    }

    static func upsert(_ draft: ReferenceDataDraft, into array: inout [Tool]) {
        if let id = draft.entityID, let index = array.firstIndex(where: { $0.id == id }) {
            array[index].name = draft.name
            array[index].sortOrder = draft.sortOrder
            array[index].isActive = draft.isActive
            array[index].groupID = draft.parentID
            if let aliases = draft.searchAliases {
                array[index].searchAliases = aliases
            }
        } else {
            array.append(
                Tool(
                    id: UUID(),
                    name: draft.name,
                    groupID: draft.parentID,
                    searchAliases: draft.searchAliases ?? "",
                    sortOrder: draft.sortOrder,
                    isActive: draft.isActive
                )
            )
        }
    }

    static func setActive(_ id: UUID, isActive: Bool, in array: inout [Tool]) {
        guard let index = array.firstIndex(where: { $0.id == id }) else { return }
        array[index].isActive = isActive
    }

    static func delete(_ id: UUID, from array: inout [Tool]) {
        array.removeAll { $0.id == id }
    }
}

extension Tool: ReferenceNamedItem {}
