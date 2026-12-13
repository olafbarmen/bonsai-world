//
//  ContextToolsActionResolver.swift
//  Bonsai World
//
//  Same Context Tools catalog the sidebar shows — shared so BonsAI can name
//  the real buttons instead of inventing app steps.
//

import Foundation

@MainActor
enum ContextToolsActionResolver {
    /// Actions currently visible in Context Tools for this workspace state.
    static func sectionActions(
        appState: AppState,
        treeService: TreeService,
        potService: PotService,
        displayTableService: DisplayTableService,
        yamadoriService: YamadoriService,
        seedBatchService: SeedBatchService,
        nurseryPropagationService: NurseryPropagationService,
        treeProjectService: TreeProjectService
    ) -> [ActionDefinition] {
        ContextQuickActionsCatalog.actions(
            for: appState.selectedSection,
            treesContext: ContextQuickActionsCatalog.TreesContext(
                selectedTreeID: appState.selectedTreeID ?? appState.treeWorkspaceTreeID,
                interactionMode: appState.treeDetailInteractionMode,
                isInCare: (appState.selectedTreeID ?? appState.treeWorkspaceTreeID).flatMap {
                    treeService.getTree(id: $0)?.isInCare
                } ?? true,
                isFavorite: (appState.selectedTreeID ?? appState.treeWorkspaceTreeID).map {
                    treeService.isFavoriteTree($0)
                } ?? false,
                isTreeWorkspaceWindow: appState.isTreeWorkspaceWindow,
                isYamadoriNursery: (appState.selectedTreeID ?? appState.treeWorkspaceTreeID).flatMap {
                    treeService.getTree(id: $0)?.yamadoriNursery
                } ?? false
            ),
            collectionsContext: ContextQuickActionsCatalog.CollectionsContext(
                selectedCollectionID: appState.selectedCollectionID,
                selectedCollectionIsManual: appState.selectedCollectionID.flatMap {
                    treeService.collection(id: $0)?.isManual
                } ?? false,
                interactionMode: appState.collectionDetailInteractionMode
            ),
            potsContext: ContextQuickActionsCatalog.PotsContext(
                selectedPotID: appState.selectedPotID,
                interactionMode: appState.potDetailInteractionMode,
                status: appState.selectedPotID.flatMap { potService.getPot(id: $0)?.status }
            ),
            tablesContext: ContextQuickActionsCatalog.TablesContext(
                selectedDisplayTableID: appState.selectedDisplayTableID,
                interactionMode: appState.displayTableDetailInteractionMode,
                status: appState.selectedDisplayTableID.flatMap {
                    displayTableService.getDisplayTable(id: $0)?.status
                }
            ),
            yamadoriContext: ContextQuickActionsCatalog.YamadoriContext(
                selectedYamadoriID: appState.selectedYamadoriID,
                selectedYamadoriFindID: appState.selectedYamadoriFindID,
                interactionMode: appState.yamadoriDetailInteractionMode,
                status: appState.selectedYamadoriFindID.flatMap {
                    yamadoriService.getFind(id: $0)?.status
                }
            ),
            fieldTreeContext: {
                let project = appState.selectedFieldTreeProjectID.flatMap {
                    nurseryPropagationService.project(id: $0)
                }
                return ContextQuickActionsCatalog.FieldTreeContext(
                    selectedProjectID: project?.id,
                    interactionMode: appState.fieldTreeDetailInteractionMode,
                    isActive: project?.isActive ?? false,
                    canTransfer: project.map {
                        $0.stage.canCreateTree && $0.createdTreeIDs.count < max($0.quantity, 1)
                    } ?? false
                )
            }(),
            vegetativeContext: {
                let kind: NurseryPropagationKind? = switch appState.selectedSection {
                case .nurseryCuttings: .cutting
                case .nurseryAirLayers: .airLayer
                case .nurseryGrafting: .grafting
                default: nil
                }
                guard let kind else { return .none }
                let projectID = appState.selectedNurseryPropagationProjectID(for: kind)
                let project = projectID.flatMap { nurseryPropagationService.project(id: $0) }
                let next = project.flatMap { nextNurseryStage(for: $0) }
                let canAdvance = next.map { $0 != .completed } ?? false
                return ContextQuickActionsCatalog.VegetativePropagationContext(
                    selectedProjectID: project?.id,
                    interactionMode: appState.nurseryPropagationDetailInteractionMode,
                    singularTitle: kind.singularTitle,
                    isActive: project?.isActive ?? false,
                    canAdvance: canAdvance,
                    advanceTitle: next?.advanceActionTitle(for: kind) ?? "Advance",
                    canTransfer: project.map {
                        $0.stage.canCreateTree && $0.createdTreeIDs.count < max($0.quantity, 1)
                    } ?? false,
                    transferTitle: kind == .fieldTree ? "Generate Tree…" : "Transfer to Tree…"
                )
            }(),
            seedsContext: {
                let batch = appState.selectedSeedBatchID.flatMap { seedBatchService.batch(id: $0) }
                return ContextQuickActionsCatalog.SeedsContext(
                    selectedBatchID: batch?.id,
                    stage: batch?.stage,
                    canCreateTrees: batch.map {
                        $0.stage == .developing
                            || $0.stage == .seedling
                            || $0.selectedTreeCount > $0.createdTreeIDs.count
                    } ?? false,
                    isEditing: appState.isEditingSeedBatch
                )
            }(),
            projectsContext: {
                let project = appState.selectedProjectID.flatMap { treeProjectService.project(id: $0) }
                let linkCandidates = treeService.treesInCare.filter { tree in
                    guard let project else { return false }
                    return !project.treeIDs.contains(tree.id)
                }
                return ContextQuickActionsCatalog.ProjectsContext(
                    selectedProjectID: project?.id,
                    isActive: project?.status == .active,
                    canMoveToTree: project?.canMoveToTree ?? false,
                    canLinkTree: !(linkCandidates.isEmpty)
                )
            }(),
            mediaSelectedImageID: appState.selectedMediaImageID,
            selectedInventoryStockID: appState.selectedInventoryStockID,
            inventoryStockInteractionMode: appState.inventoryStockDetailInteractionMode,
            selectedSoilStockID: appState.selectedSoilStockID,
            selectedSoilMixID: appState.selectedSoilMixID,
            soilStockInteractionMode: appState.soilStockDetailInteractionMode,
            greenhouseSelectedID: appState.selectedGreenhouseID
        )
    }

    /// Search (global) + section tools — same set the sidebar lists under Context Tools.
    static func visibleActions(
        appState: AppState,
        treeService: TreeService,
        potService: PotService,
        displayTableService: DisplayTableService,
        yamadoriService: YamadoriService,
        seedBatchService: SeedBatchService,
        nurseryPropagationService: NurseryPropagationService,
        treeProjectService: TreeProjectService
    ) -> [ActionDefinition] {
        GlobalQuickActionsCatalog.actions + sectionActions(
            appState: appState,
            treeService: treeService,
            potService: potService,
            displayTableService: displayTableService,
            yamadoriService: yamadoriService,
            seedBatchService: seedBatchService,
            nurseryPropagationService: nurseryPropagationService,
            treeProjectService: treeProjectService
        )
    }

    /// Same next-stage path as NurseryPropagationDetailView / Sidebar Context Tools.
    private static func nextNurseryStage(for project: NurseryPropagationProject) -> NurseryPropagationStage? {
        let path = project.kind.mainPath
        if project.kind == .cutting || project.kind == .airLayer, project.stage == .developing {
            return .potted
        }
        guard let index = path.firstIndex(of: project.stage), index + 1 < path.count else {
            return nil
        }
        return path[index + 1]
    }
}
