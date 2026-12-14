//
//  BonsAIMacHost.swift
//  Bonsai World
//
//  Knowledge → BonsAI. Tree context is set when opened from a tree profile.
//

import SwiftUI

struct BonsAIMacHost: View {
    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(WorkService.self) private var workService
    @Environment(JournalService.self) private var journalService
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService
    @State private var compose = BonsAIComposeSession()

    var body: some View {
        BonsAIChatView(
            context: context,
            libraryTreeID: appState.bonsaiContextTreeID,
            onOpenAddOn: { appState.openBonsAIAddOn() },
            compose: compose
        )
        // Keep host from publishing a tall ideal size into the window.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .bonsaiWorkspaceNavigationTitle("BonsAI")
        .id(contextIdentity)
        .onAppear {
            applyHelperSeedIfNeeded()
        }
        .onChange(of: contextIdentity) { _, _ in
            compose = BonsAIComposeSession()
            applyHelperSeedIfNeeded()
        }
    }

    private func applyHelperSeedIfNeeded() {
        if let seed = BonsAIHelperSeed.take() {
            compose.draft = seed
        }
    }

    private var contextIdentity: String {
        let tree = appState.bonsaiContextTreeID?.uuidString ?? "general"
        return "\(tree)-\(appState.bonsaiContextGeneration)"
    }

    private var context: BonsAIContext {
        guard let treeID = appState.bonsaiContextTreeID,
              let tree = treeService.getTree(id: treeID) else {
            return BonsAIContext(tree: nil, gardenSensors: gardenSensorsBlock)
        }
        let healthCause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        let health = healthCause.isEmpty
            ? tree.healthStatus.title
            : "\(tree.healthStatus.title). \(healthCause)"
        let profile = BonsAIKnowledgeSupport.resolveProfile(
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID,
            botanicalName: tree.botanicalName
        )
        return BonsAIContext(tree: BonsAITreeContext(
            name: BonsAIContextText.displayName(
                nickname: tree.nickname,
                bonsaiName: tree.bonsaiName,
                botanicalName: tree.botanicalName
            ),
            species: BonsAIContextText.recorded(tree.botanicalName),
            age: BonsAIContextText.age(years: tree.ageInWholeYears()),
            size: BonsAIContextText.size(
                sizeClass: tree.sizeClassID.flatMap { referenceData.sizeClass(id: $0)?.name },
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
            location: BonsAIContextText.recorded(
                referenceData.location(id: tree.locationID)?.name ?? ""
            ),
            lastRepot: BonsAIContextText.lastRepot(date: tree.lastRepottedDate),
            history: history(for: tree),
            workLog: workLog(for: tree.id),
            speciesKnowledge: profile.map(BonsAIKnowledgeSupport.speciesDigest(for:)) ?? "",
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID
        ), gardenSensors: gardenSensorsBlock)
    }

    private var gardenSensorsBlock: String {
        BonsAIGardenSensorContext.promptBlock(
            telldus: telldusService,
            rainPoint: rainPointService,
            locationName: { referenceData.location(id: $0)?.name }
        )
    }

    private func history(for tree: Tree) -> String {
        var parts: [String] = []
        let known = tree.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
        if !known.isEmpty { parts.append(known) }
        let notes = tree.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty { parts.append(notes) }
        let journal = journalService.history(for: tree.id).prefix(8).map { entry in
            let date = entry.recordedAt.formatted(date: .abbreviated, time: .omitted)
            return "\(date): \(entry.text)"
        }
        parts.append(contentsOf: journal)
        return parts.joined(separator: "\n")
    }

    private func workLog(for treeID: UUID) -> String {
        workService.history(for: treeID).prefix(12).map { record in
            let name = workService.workType(id: record.workTypeID)?.name
                ?? CanonicalWorkTypeID.name(for: record.workTypeID)
            let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
            let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if notes.isEmpty { return "\(date) — \(name)" }
            return "\(date) — \(name): \(notes)"
        }
        .joined(separator: "\n")
    }
}
