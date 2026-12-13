//
//  ToolStockCatalogFields.swift
//  Bonsai World
//
//  Add / Edit Tool stock — Tool Group → Type (filtered) → Brand (catalog + manual).
//

import SwiftUI

struct ToolStockCatalogFields: View {
    @Binding var catalogItemID: UUID?
    @Binding var brand: String
    @Binding var toolGroupID: UUID?

    let toolGroups: [ToolGroup]
    let tools: [Tool]
    let toolBrands: [ToolBrand]

    private var typesInSelectedGroup: [Tool] {
        guard let toolGroupID else { return [] }
        return tools
            .filter { $0.isActive && $0.groupID == toolGroupID }
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
    }

    private var activeGroups: [ToolGroup] {
        toolGroups
            .filter(\.isActive)
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
    }

    private var activeBrands: [ToolBrand] {
        toolBrands
            .filter(\.isActive)
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
    }

    private var brandNames: Set<String> {
        Set(activeBrands.map(\.name))
    }

    var body: some View {
        Picker("Tool Group", selection: Binding(
            get: { toolGroupID },
            set: { newGroup in
                toolGroupID = newGroup
                if let catalogItemID,
                   let tool = tools.first(where: { $0.id == catalogItemID }),
                   tool.groupID != newGroup {
                    self.catalogItemID = nil
                }
            }
        )) {
            Text("Select group").tag(Optional<UUID>.none)
            ForEach(activeGroups) { group in
                Text(group.name).tag(Optional(group.id))
            }
        }

        Picker("Type", selection: $catalogItemID) {
            Text("Select type").tag(Optional<UUID>.none)
            ForEach(typesInSelectedGroup) { tool in
                Text(tool.name).tag(Optional(tool.id))
            }
        }
        .disabled(toolGroupID == nil)

        Picker("Brand", selection: Binding(
            get: { brand },
            set: { brand = $0 }
        )) {
            Text("None").tag("")
            ForEach(activeBrands) { item in
                Text(item.name).tag(item.name)
            }
            if !brand.isEmpty, !brandNames.contains(brand) {
                Text(brand).tag(brand)
            }
        }

        TextField("Or type a brand", text: $brand)
    }

    /// Sync group from an already chosen type (restore draft / open edit).
    static func groupID(forCatalogItemID catalogItemID: UUID?, tools: [Tool]) -> UUID? {
        guard let catalogItemID else { return nil }
        return tools.first(where: { $0.id == catalogItemID })?.groupID
    }
}
