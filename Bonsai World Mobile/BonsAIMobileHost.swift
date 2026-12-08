//
//  BonsAIMobileHost.swift
//  Bonsai World
//
//  Knowledge → BonsAI. A tree id attaches that tree as context.
//

import SwiftUI

struct BonsAIMobileHost: View {
    @Environment(DemoLibrary.self) private var library
    var treeID: UUID?

    var body: some View {
        BonsAIChatView(context: context)
            .navigationTitle("BonsAI")
            .navigationBarTitleDisplayMode(.inline)
    }

    private var context: BonsAIContext {
        guard let treeID, let tree = library.tree(id: treeID) else {
            return BonsAIContext(tree: nil)
        }
        let healthCause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        let health = healthCause.isEmpty
            ? tree.healthStatus.title
            : "\(tree.healthStatus.title). \(healthCause)"
        let known = tree.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = tree.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let history = [known, notes].filter { !$0.isEmpty }.joined(separator: "\n")
        let profile = BonsAIKnowledgeSupport.resolveProfile(
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID,
            botanicalName: tree.botanicalName
        )
        return BonsAIContext(tree: BonsAITreeContext(
            name: MobileTreePresentation.title(for: tree),
            species: BonsAIContextText.recorded(tree.botanicalName),
            age: BonsAIContextText.age(years: tree.ageInWholeYears()),
            size: BonsAIContextText.size(
                sizeClass: tree.sizeClassID.flatMap { id in
                    library.orderedSizeClasses.first { $0.id == id }?.name
                },
                heightMillimetres: tree.heightMillimetres,
                crownWidthMillimetres: tree.crownWidthMillimetres,
                nebariWidthMillimetres: tree.nebariWidthMillimetres,
                trunkDiameterMillimetres: tree.trunkDiameterMillimetres
            ),
            health: health,
            placement: BonsAIContextText.placement(
                strategy: tree.placementStrategy,
                season: tree.seasonPlacement
            ),
            location: BonsAIContextText.recorded(library.locationName(for: tree.locationID) ?? ""),
            lastRepot: BonsAIContextText.lastRepot(date: tree.lastRepottedDate),
            history: history,
            workLog: workLog(for: tree.id),
            speciesKnowledge: profile.map(BonsAIKnowledgeSupport.speciesDigest(for:)) ?? "",
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID
        ))
    }

    private func workLog(for treeID: UUID) -> String {
        library.work(for: treeID).prefix(12).map { record in
            let name = library.orderedWorkTypes.first { $0.id == record.workTypeID }?.name
                ?? CanonicalWorkTypeID.name(for: record.workTypeID)
            let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
            let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if notes.isEmpty { return "\(date) — \(name)" }
            return "\(date) — \(name): \(notes)"
        }
        .joined(separator: "\n")
    }
}
