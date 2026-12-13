//
//  ContextQuickActionsCatalog.swift
//  Bonsai World
//
//  World-specific Context Quick Actions per AppRoute (Architecture Version 2).
//  Trees / Pots / Yamadori creates live here (not Global). Search stays Global.
//

import Foundation

enum ContextQuickActionsCatalog {
    static let newCollectionID = "context.collection.newCollection"
    static let addTreeToCollectionID = "context.collection.addTree"
    static let editCollectionID = "context.collection.editCollection"
    static let deleteCollectionID = "context.collection.deleteCollection"
    static let finishCollectionEditID = "context.collection.finish"
    static let newLocationID = "context.locations.newLocation"
    static let cropPhotoID = "context.media.cropPhoto"
    static let deleteImageID = "context.media.deleteImage"
    static let importPhotosID = "context.media.importPhotos"
    static let nurseryNewItemID = "context.nursery.newItem"
    static let editNurseryPropagationID = "context.nursery.edit"
    static let finishNurseryPropagationEditID = "context.nursery.finish"
    static let showAllNurseryProjectsID = "context.nursery.showAll"
    static let nurseryAdvanceStageID = "context.nursery.advanceStage"
    static let nurseryTransferToTreeID = "context.nursery.transferToTree"
    static let nurseryMarkFailedID = "context.nursery.markFailed"
    static let nurseryDeleteID = "context.nursery.delete"
    static let editFieldTreeID = "context.fieldTree.edit"
    static let finishFieldTreeEditID = "context.fieldTree.finish"
    static let addFieldTreeTaskID = "context.fieldTree.addTask"

    // Seeds — batch selected (mirrors Seed Batch Detail → Actions)
    static let seedStartStratificationID = "context.seeds.startStratification"
    static let seedSkipToReadyToSowID = "context.seeds.skipToReadyToSow"
    static let seedCompleteCurrentPhaseID = "context.seeds.completeCurrentPhase"
    static let seedExtendPhaseID = "context.seeds.extendPhase"
    static let seedChangeTimeID = "context.seeds.changeTime"
    static let seedRecordSowingID = "context.seeds.recordSowing"
    static let seedRecordGerminationID = "context.seeds.recordGermination"
    static let seedUpdateSurvivalID = "context.seeds.updateSurvival"
    static let seedSeparateSeedlingsID = "context.seeds.separateSeedlings"
    static let seedCreateTreesID = "context.seeds.createTrees"
    static let seedMarkFailedID = "context.seeds.markFailed"
    static let seedDeleteBatchID = "context.seeds.deleteBatch"
    static let seedShowAllBatchesID = "context.seeds.showAllBatches"
    static let seedEditBatchID = "context.seeds.editBatch"
    static let seedFinishEditID = "context.seeds.finishEdit"

    // Trees — view (tree selected)
    static let editTreeID = "context.trees.editTree"
    static let addActivityID = "context.trees.addActivity"
    static let addImageID = "context.trees.addImage"
    static let viewImagesID = "context.trees.viewImages"
    static let showOnMapID = "context.trees.showOnMap"
    static let openTreeWorkspaceID = "context.trees.openTreeWorkspace"
    static let duplicateTreeID = "context.trees.duplicateTree"
    static let deleteTreeID = "context.trees.deleteTree"
    static let returnToCareID = "context.trees.returnToCare"
    static let addMeasurementID = "context.trees.addMeasurement"
    static let addJournalID = "context.trees.addJournal"
    static let viewTreeHistoryID = "context.trees.viewTreeHistory"
    static let openBonsAIID = "context.trees.openBonsAI"
    static let addToFavoriteTreesID = "context.trees.addToFavoriteTrees"
    static let removeFromFavoriteTreesID = "context.trees.removeFromFavoriteTrees"

    // Trees — edit mode (Auto Save; Finish leaves Edit Mode — standard for future editors)
    static let cancelTreeEditID = "context.trees.cancel"

    // Pots — view (pot selected)
    static let editPotID = "context.pots.editPot"
    static let addPotImageID = "context.pots.addImage"
    static let markPotSoldID = "context.pots.markSold"
    static let markPotBrokenID = "context.pots.markBroken"
    static let markPotRetiredID = "context.pots.markRetired"
    static let returnPotToAvailableID = "context.pots.returnToAvailable"
    static let deletePotID = "context.pots.deletePot"

    // Pots — edit mode
    static let cancelPotEditID = "context.pots.cancel"

    // Tables — view
    static let editDisplayTableID = "context.tables.editTable"
    static let addDisplayTableImageID = "context.tables.addImage"
    static let markDisplayTableSoldID = "context.tables.markSold"
    static let markDisplayTableBrokenID = "context.tables.markBroken"
    static let markDisplayTableRetiredID = "context.tables.markRetired"
    static let returnDisplayTableToAvailableID = "context.tables.returnToAvailable"
    static let deleteDisplayTableID = "context.tables.deleteTable"
    static let cancelDisplayTableEditID = "context.tables.cancel"

    static let addSoilID = "context.soil.addSoil"
    static let newSoilMixID = "context.soil.newMix"
    static let editSoilMixID = "context.soil.editMix"
    static let deleteSoilMixID = "context.soil.deleteMix"
    static let startSoilStocktakeID = "context.soil.startStocktake"
    static let stockReportID = "context.inventory.stockReport"
    static let soilGuidesID = "context.soil.openGuides"
    static let addInventoryStockID = "context.inventory.addStock"
    static let editInventoryStockID = "context.inventory.editStock"
    static let finishInventoryStockEditID = "context.inventory.finishStockEdit"
    static let copyInventoryStockID = "context.inventory.copyStock"
    static let deleteInventoryStockID = "context.inventory.deleteStock"
    static let editSoilStockID = "context.soil.editStock"
    static let finishSoilStockEditID = "context.soil.finishStockEdit"
    static let exportStockReportID = "context.inventory.exportStockReport"
    static let newGardenID = "context.locations.newGarden"
    static let newGreenhouseID = "context.garden.newGreenhouse"
    static let editGreenhouseID = "context.garden.editGreenhouse"
    static let deleteGreenhouseID = "context.garden.deleteGreenhouse"
    static let newTaskID = "context.tasks.newTask"
    static let manageSchedulesID = "context.tasks.manageSchedules"
    static let completeAllTasksID = "context.tasks.completeAll"
    static let addMediaLibraryItemID = "context.media.addLibraryItem"
    static let addKnowledgeResourceID = "context.knowledge.addResource"
    static let addSimpleCatalogEntryID = "context.catalog.addEntry"

    // Yamadori — view
    static let editYamadoriID = "context.yamadori.edit"
    static let addYamadoriFindID = "context.yamadori.addFind"
    static let duplicateYamadoriFindID = "context.yamadori.duplicateFind"
    static let addYamadoriObservationID = "context.yamadori.addObservation"
    static let addYamadoriImageID = "context.yamadori.addImage"
    static let advanceYamadoriStatusID = "context.yamadori.advanceStatus"
    static let markYamadoriCollectedID = "context.yamadori.markCollected"
    static let transferYamadoriToTreeID = "context.yamadori.transferToTree"
    static let abandonYamadoriID = "context.yamadori.abandon"
    static let archiveYamadoriID = "context.yamadori.archive"
    static let deleteYamadoriID = "context.yamadori.delete"
    static let cancelYamadoriEditID = "context.yamadori.cancel"

    // Projects
    static let newProjectID = "context.projects.new"
    static let moveProjectToTreeID = "context.projects.moveToTree"
    static let changeProjectStyleID = "context.projects.changeStyle"
    static let linkProjectTreeID = "context.projects.linkTree"
    static let discardProjectID = "context.projects.discard"
    static let addProjectInspirationPhotoID = "context.projects.addInspirationPhoto"
    static let addProjectPhotoID = "context.projects.addProjectPhoto"

    /// Context for Trees Quick Actions (selection + interaction mode).
    struct TreesContext: Hashable, Sendable {
        var selectedTreeID: UUID?
        var interactionMode: TreeDetailInteractionMode
        /// Former Trees (not in care) are view-only — no Edit / Add Photo.
        var isInCare: Bool = true
        var isFavorite: Bool = false
        /// Dedicated Tree Workspace window — hide “Open Tree Workspace” there.
        var isTreeWorkspaceWindow: Bool = false
        /// Yamadori nursery tree — show Move to My Trees in Context Tools.
        var isYamadoriNursery: Bool = false

        static let none = TreesContext(
            selectedTreeID: nil,
            interactionMode: .viewing,
            isInCare: true,
            isFavorite: false,
            isTreeWorkspaceWindow: false,
            isYamadoriNursery: false
        )
    }

    /// Context for Collections Quick Actions (selection + interaction mode).
    struct CollectionsContext: Hashable, Sendable {
        var selectedCollectionID: UUID?
        var selectedCollectionIsManual: Bool
        var interactionMode: TreeDetailInteractionMode

        static let none = CollectionsContext(
            selectedCollectionID: nil,
            selectedCollectionIsManual: false,
            interactionMode: .viewing
        )
    }

    /// Placeholder / module actions for the selected route.
    /// Context for Pots Quick Actions (selection + interaction mode + status).
    struct PotsContext: Hashable, Sendable {
        var selectedPotID: UUID?
        var interactionMode: TreeDetailInteractionMode
        var status: PotStatus?

        static let none = PotsContext(selectedPotID: nil, interactionMode: .viewing, status: nil)
    }

    struct TablesContext: Hashable, Sendable {
        var selectedDisplayTableID: UUID?
        var interactionMode: TreeDetailInteractionMode
        var status: DisplayTableStatus?

        static let none = TablesContext(selectedDisplayTableID: nil, interactionMode: .viewing, status: nil)
    }

    struct YamadoriContext: Hashable, Sendable {
        var selectedYamadoriID: UUID?
        var selectedYamadoriFindID: UUID?
        var interactionMode: TreeDetailInteractionMode
        var status: YamadoriStatus?

        static let none = YamadoriContext(
            selectedYamadoriID: nil,
            selectedYamadoriFindID: nil,
            interactionMode: .viewing,
            status: nil
        )
    }

    struct FieldTreeContext: Hashable, Sendable {
        var selectedProjectID: UUID?
        var interactionMode: TreeDetailInteractionMode
        var isActive: Bool = false
        var canTransfer: Bool = false

        static let none = FieldTreeContext(
            selectedProjectID: nil,
            interactionMode: .viewing,
            isActive: false,
            canTransfer: false
        )
    }

    struct VegetativePropagationContext: Hashable, Sendable {
        var selectedProjectID: UUID?
        var interactionMode: TreeDetailInteractionMode
        var singularTitle: String
        var isActive: Bool = false
        var canAdvance: Bool = false
        var advanceTitle: String = "Advance"
        var canTransfer: Bool = false
        var transferTitle: String = "Transfer to Tree…"

        static let none = VegetativePropagationContext(
            selectedProjectID: nil,
            interactionMode: .viewing,
            singularTitle: "Project",
            isActive: false,
            canAdvance: false,
            advanceTitle: "Advance",
            canTransfer: false,
            transferTitle: "Transfer to Tree…"
        )
    }

    struct SeedsContext: Hashable, Sendable {
        var selectedBatchID: UUID?
        var stage: SeedBatchStage?
        /// When true, Create Trees is offered (same gate as Seed Batch Detail).
        var canCreateTrees: Bool = false
        /// Edit Mode — Nickname / Notes (Tree Edit Mode parity).
        var isEditing: Bool = false

        static let none = SeedsContext(
            selectedBatchID: nil,
            stage: nil,
            canCreateTrees: false,
            isEditing: false
        )
    }

    struct ProjectsContext: Hashable, Sendable {
        var selectedProjectID: UUID?
        var isActive: Bool = false
        var canMoveToTree: Bool = false
        var canLinkTree: Bool = false

        static let none = ProjectsContext(
            selectedProjectID: nil,
            isActive: false,
            canMoveToTree: false,
            canLinkTree: false
        )
    }

    static func actions(
        for section: AppRoute?,
        treesContext: TreesContext = .none,
        collectionsContext: CollectionsContext = .none,
        potsContext: PotsContext = .none,
        tablesContext: TablesContext = .none,
        yamadoriContext: YamadoriContext = .none,
        fieldTreeContext: FieldTreeContext = .none,
        vegetativeContext: VegetativePropagationContext = .none,
        seedsContext: SeedsContext = .none,
        projectsContext: ProjectsContext = .none,
        mediaSelectedImageID: UUID? = nil,
        selectedInventoryStockID: UUID? = nil,
        inventoryStockInteractionMode: TreeDetailInteractionMode = .viewing,
        selectedSoilStockID: UUID? = nil,
        selectedSoilMixID: UUID? = nil,
        soilStockInteractionMode: TreeDetailInteractionMode = .viewing,
        greenhouseSelectedID: UUID? = nil
    ) -> [ActionDefinition] {
        guard let section else { return [] }

        switch section {
        case .dashboard:
            // Tasks owns Today / overdue / upcoming. No Dashboard-only task shortcuts.
            return []

        case .locationsPlaces, .locationsMap:
            return [
                ActionDefinition(
                    id: ContextQuickActionsCatalog.newLocationID,
                    title: "Add Location",
                    systemImage: "mappin.and.ellipse",
                    availability: .available,
                    help: "Create a Location in Reference Data"
                )
            ]

        case .locationsGardens:
            return [
                ActionDefinition(
                    id: newGardenID,
                    title: "Add Garden",
                    systemImage: "leaf.circle",
                    availability: .available,
                    help: "Add a garden to your profile"
                )
            ]

        case .locationsGreenhouses:
            return greenhouseModuleActions(selectedGreenhouseID: greenhouseSelectedID)

        case .gardenCollections:
            var actions = collectionsActions(collectionsContext)
            if treesContext.selectedTreeID != nil, treesContext.interactionMode == .viewing {
                actions.append(openBonsAIAction())
            }
            return actions

        case .gardenTrees:
            return treesModuleActions(treesContext)
        case .shaping:
            // List hub only — open an existing tree in Shaping; no Blank / Duplicate Add Tree.
            return shapingModuleActions(treesContext)

        case .inventoryPots:
            return potsModuleActions(potsContext) + [
                ActionDefinition(
                    id: stockReportID,
                    title: "Stock Report",
                    systemImage: "chart.bar.doc.horizontal",
                    availability: .available,
                    help: "Open the inventory stock report"
                )
            ]

        case .inventoryTables:
            return tablesModuleActions(tablesContext)

        case .inventorySoil, .inventorySoilComponents, .inventorySoilMixes:
            if soilStockInteractionMode.isEditing {
                return [
                    ActionDefinition(
                        id: finishSoilStockEditID,
                        title: "Finish",
                        systemImage: "checkmark.circle",
                        availability: .available,
                        help: "Save changes and leave Edit Mode"
                    )
                ]
            }
            var soilActions: [ActionDefinition] = [
                ActionDefinition(
                    id: addSoilID,
                    title: "Add Soil",
                    systemImage: "plus",
                    availability: .available,
                    help: "Add a catalog soil type to stock with bag counts"
                ),
                ActionDefinition(
                    id: newSoilMixID,
                    title: "Add Mix",
                    systemImage: "list.bullet.rectangle",
                    availability: .available,
                    help: "Create a soil mix recipe"
                ),
                ActionDefinition(
                    id: startSoilStocktakeID,
                    title: "Start Stocktake",
                    systemImage: "checklist",
                    availability: .available,
                    help: "Count physical soil stock and set a new baseline"
                ),
                ActionDefinition(
                    id: stockReportID,
                    title: "Stock Report",
                    systemImage: "chart.bar.doc.horizontal",
                    availability: .available,
                    help: "Open the inventory stock report"
                ),
                ActionDefinition(
                    id: soilGuidesID,
                    title: "Soil & Substrate",
                    systemImage: "book",
                    availability: .available,
                    help: "Open Bonsai Handbook → Soil & Substrate"
                )
            ]
            if selectedSoilStockID != nil {
                soilActions.insert(
                    ActionDefinition(
                        id: editSoilStockID,
                        title: "Edit Soil",
                        systemImage: "pencil",
                        availability: .available,
                        help: "Edit the selected soil stock line"
                    ),
                    at: 1
                )
            }
            if selectedSoilMixID != nil {
                soilActions.insert(
                    ActionDefinition(
                        id: editSoilMixID,
                        title: "Edit Mix",
                        systemImage: "pencil",
                        availability: .available,
                        help: "Edit name, notes, context, and composition of the selected mix"
                    ),
                    at: 1
                )
                soilActions.insert(
                    ActionDefinition(
                        id: deleteSoilMixID,
                        title: "Delete Mix",
                        systemImage: "trash",
                        availability: .available,
                        help: "Delete the selected soil mix"
                    ),
                    at: 2
                )
            }
            return soilActions

        case .inventoryWire, .inventoryTools, .inventoryChemicals,
             .inventoryConsumables, .inventoryFertilizers:
            let kind = InventoryStockKind.kind(for: section) ?? .wire
            if inventoryStockInteractionMode.isEditing {
                return [
                    ActionDefinition(
                        id: finishInventoryStockEditID,
                        title: "Finish",
                        systemImage: "checkmark.circle",
                        availability: .available,
                        help: "Save changes and leave Edit Mode"
                    )
                ]
            }
            let hasSelection = selectedInventoryStockID != nil
            let selectionAvailability: ActionAvailability = hasSelection
                ? .available
                : .disabled(reason: "Select a stock line first")
            return [
                ActionDefinition(
                    id: addInventoryStockID,
                    title: kind.addButtonTitle,
                    systemImage: "plus",
                    availability: .available,
                    help: "Add a stock line"
                ),
                ActionDefinition(
                    id: editInventoryStockID,
                    title: "Edit",
                    systemImage: "pencil",
                    availability: selectionAvailability,
                    help: "Edit the selected stock line"
                ),
                ActionDefinition(
                    id: copyInventoryStockID,
                    title: "Copy",
                    systemImage: "doc.on.doc",
                    availability: selectionAvailability,
                    help: "Duplicate the selected stock line, then edit quantity or type"
                ),
                ActionDefinition(
                    id: deleteInventoryStockID,
                    title: "Delete",
                    systemImage: "trash",
                    availability: selectionAvailability,
                    help: "Remove the selected stock line from inventory"
                ),
                ActionDefinition(
                    id: stockReportID,
                    title: "Stock Report",
                    systemImage: "chart.bar.doc.horizontal",
                    availability: .available,
                    help: "Open the inventory stock report"
                )
            ]

        case .inventoryStockReport:
            return [
                ActionDefinition(
                    id: exportStockReportID,
                    title: "Export Excel",
                    systemImage: "square.and.arrow.up",
                    availability: .available,
                    help: "Export the stock report as Excel"
                )
            ]

        case .nurseryYamadori:
            if treesContext.selectedTreeID != nil {
                // Tree tools (Move to My Trees sits under the Tree section when nursery).
                return treesActions(treesContext)
            }
            return yamadoriModuleActions(yamadoriContext)

        case .mediaImages:
            return mediaImagesActions(selectedImageID: mediaSelectedImageID)

        case .mediaDocuments, .mediaNotes, .mediaVideo, .mediaAudio:
            let kind: MediaLibraryKind = switch section {
            case .mediaDocuments: .document
            case .mediaNotes: .note
            case .mediaVideo: .video
            default: .audio
            }
            return [
                ActionDefinition(
                    id: addMediaLibraryItemID,
                    title: "Add \(kind.singularTitle)",
                    systemImage: "plus",
                    availability: .available,
                    help: "Add a \(kind.singularTitle.lowercased()) to the library"
                )
            ]

        case .knowledgeQuickGuides, .knowledgeFAQ, .knowledgeCourses,
             .knowledgeVideos, .knowledgeExternalLinks:
            let kind: KnowledgeResourceKind = switch section {
            case .knowledgeQuickGuides: .quickGuide
            case .knowledgeFAQ: .faq
            case .knowledgeCourses: .course
            case .knowledgeVideos: .videoTutorial
            default: .externalLink
            }
            return [
                ActionDefinition(
                    id: addKnowledgeResourceID,
                    title: "Add \(kind.singularTitle)",
                    systemImage: "plus",
                    availability: .available,
                    help: "Add a \(kind.singularTitle.lowercased())"
                )
            ]

        case .economyOverview:
            return []

        case .projectsList:
            return projectsActions(projectsContext)

        case .workshopCalendar, .workshopTasks,
             .economyPurchases, .economySales, .economyExpenses, .economyIncome,
             .economyTreeValue, .economyPotValue, .economyInventoryValue, .economyReports,
             .socialContacts, .socialLinks:
            let kind = SimpleCatalogKind.allCases.first { $0.route == section }
            let title = kind.map { "Add \($0.title)" } ?? "Add"
            return [
                ActionDefinition(
                    id: addSimpleCatalogEntryID,
                    title: title,
                    systemImage: "plus",
                    availability: .available,
                    help: "Create a new entry"
                )
            ]

        case .workshopWork:
            return []

        case .tasksOverdue, .tasksToday, .tasksThisWeek, .tasksThisMonth, .tasksThisYear, .tasksNextYear:
            return [
                ActionDefinition(
                    id: newTaskID,
                    title: "New Task",
                    systemImage: "plus",
                    availability: .available,
                    help: "Schedule a new task"
                ),
                ActionDefinition(
                    id: manageSchedulesID,
                    title: "Manage Schedules",
                    systemImage: "repeat",
                    availability: .available,
                    help: "View, pause, or delete recurring schedules"
                ),
                ActionDefinition(
                    id: completeAllTasksID,
                    title: "Complete All",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Complete every instant task due in this horizon"
                )
            ]

        case .nurserySeeds:
            return seedsActions(seedsContext)

        case .nurseryCuttings, .nurseryAirLayers, .nurseryGrafting, .nurseryFieldTree:
            let kind: NurseryPropagationKind = switch section {
            case .nurseryCuttings: .cutting
            case .nurseryAirLayers: .airLayer
            case .nurseryGrafting: .grafting
            default: .fieldTree
            }
            if kind != .fieldTree, vegetativeContext.interactionMode == .editing,
               vegetativeContext.selectedProjectID != nil {
                return [
                    ActionDefinition(
                        id: finishNurseryPropagationEditID,
                        title: "Finish",
                        systemImage: "checkmark.circle",
                        availability: .available,
                        help: "Leave Edit Mode"
                    )
                ]
            }
            var actions: [ActionDefinition] = [
                ActionDefinition(
                    id: nurseryNewItemID,
                    title: "New \(kind.singularTitle)",
                    systemImage: "leaf.arrow.triangle.circlepath",
                    availability: .available,
                    help: "Create a nursery project — same as New in this workspace"
                )
            ]
            if kind != .fieldTree {
                actions.append(contentsOf: vegetativeActions(vegetativeContext, kind: kind))
            }
            if section == .nurseryFieldTree {
                actions.append(contentsOf: fieldTreeActions(fieldTreeContext))
            }
            return actions

        case .settings:
            return []

        default:
            return []
        }
    }

    private static func mediaImagesActions(selectedImageID: UUID?) -> [ActionDefinition] {
        [
            ActionDefinition(
                id: importPhotosID,
                title: "Import Photos",
                systemImage: "photo.badge.plus",
                availability: .available,
                help: "Import a photo from Finder into the library"
            ),
            ActionDefinition(
                id: cropPhotoID,
                title: "Crop",
                systemImage: "crop",
                availability: selectedImageID == nil
                    ? .disabled(reason: "Select an image first")
                    : .available,
                help: "Crop the display of this photo. The original file is not changed."
            ),
            ActionDefinition(
                id: deleteImageID,
                title: "Delete Image",
                systemImage: "trash",
                availability: selectedImageID == nil
                    ? .disabled(reason: "Select an image first")
                    : .available,
                help: "Remove this image from the library"
            )
        ]
    }

    private static func addTreeMenuAction() -> ActionDefinition {
        ActionDefinition(
            id: GlobalQuickActionsCatalog.addTreeMenuID,
            title: "Add Tree",
            systemImage: "leaf",
            availability: .available,
            help: "Add a blank tree or duplicate tree info from an existing one",
            children: [
                ActionDefinition(
                    id: GlobalQuickActionsCatalog.newTreeID,
                    title: "Blank Tree",
                    systemImage: "leaf",
                    availability: .available,
                    help: "Add a tree from a blank form"
                ),
                ActionDefinition(
                    id: GlobalQuickActionsCatalog.copyExistingTreeID,
                    title: "Duplicate Tree Info",
                    systemImage: "plus.square.on.square",
                    availability: .available,
                    help: "New Bonsai Name; botanics, placement, pot, and acquisition from a tree in My Trees"
                )
            ]
        )
    }

    private static func addPotAction() -> ActionDefinition {
        ActionDefinition(
            id: GlobalQuickActionsCatalog.newPotID,
            title: "Add Pot",
            systemImage: "circle.dashed",
            availability: .available,
            help: "Add a pot to your inventory"
        )
    }

    private static func addYamadoriAction() -> ActionDefinition {
        ActionDefinition(
            id: GlobalQuickActionsCatalog.newYamadoriID,
            title: "Add Yamadori",
            systemImage: "mountain.2",
            availability: .available,
            help: "Start a wild-material Yamadori project"
        )
    }

    private static func openBonsAIAction() -> ActionDefinition {
        ActionDefinition(
            id: openBonsAIID,
            title: "BonsAI",
            systemImage: "sparkles",
            availability: .available,
            help: "Ask BonsAI about this tree"
        )
    }

    /// Trees workspace — Add Tree always (except Edit Mode).
    private static func treesModuleActions(_ context: TreesContext) -> [ActionDefinition] {
        if context.interactionMode == .editing, context.selectedTreeID != nil {
            return treesActions(context)
        }
        var actions = [addTreeMenuAction()]
        actions.append(contentsOf: treesActions(context))
        return actions
    }

    /// Shaping workspace — trees that already have shaping; open one to edit areas.
    private static func shapingModuleActions(_ context: TreesContext) -> [ActionDefinition] {
        treesActions(context)
    }

    /// Pots workspace — Add Pot always (except Edit Mode).
    private static func potsModuleActions(_ context: PotsContext) -> [ActionDefinition] {
        if context.interactionMode == .editing, context.selectedPotID != nil {
            return potsActions(context)
        }
        var actions = [addPotAction()]
        actions.append(contentsOf: potsActions(context))
        return actions
    }

    private static func addDisplayTableAction() -> ActionDefinition {
        ActionDefinition(
            id: GlobalQuickActionsCatalog.newDisplayTableID,
            title: "Add Table",
            systemImage: "table.furniture",
            availability: .available,
            help: "Add an exhibition / display table to your inventory"
        )
    }

    private static func tablesModuleActions(_ context: TablesContext) -> [ActionDefinition] {
        if context.interactionMode == .editing, context.selectedDisplayTableID != nil {
            return tablesActions(context)
        }
        var actions = [addDisplayTableAction()]
        actions.append(contentsOf: tablesActions(context))
        return actions
    }

    private static func greenhouseModuleActions(selectedGreenhouseID: UUID?) -> [ActionDefinition] {
        var actions: [ActionDefinition] = [
            ActionDefinition(
                id: newGreenhouseID,
                title: "Add Greenhouse",
                systemImage: "building.2",
                availability: .available,
                help: "Add a greenhouse, tunnel, cold frame, or heat tent"
            )
        ]
        if selectedGreenhouseID != nil {
            actions.append(contentsOf: [
                ActionDefinition(
                    id: editGreenhouseID,
                    title: "Edit Greenhouse",
                    systemImage: "pencil",
                    availability: .available,
                    help: "Edit this greenhouse"
                ),
                ActionDefinition(
                    id: deleteGreenhouseID,
                    title: "Delete Greenhouse",
                    systemImage: "trash",
                    availability: .available,
                    help: "Delete this greenhouse and its Location (trees must be moved first)"
                )
            ])
        }
        return actions
    }

    private static func tablesActions(_ context: TablesContext) -> [ActionDefinition] {
        guard context.selectedDisplayTableID != nil else { return [] }

        switch context.interactionMode {
        case .editing:
            return [
                ActionDefinition(
                    id: cancelDisplayTableEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Save changes and leave Edit Mode"
                )
            ]
        case .viewing:
            var actions: [ActionDefinition] = [
                ActionDefinition(
                    id: editDisplayTableID,
                    title: "Edit Table",
                    systemImage: "pencil",
                    availability: .available,
                    help: "Edit this table's details"
                ),
                ActionDefinition(
                    id: addDisplayTableImageID,
                    title: "Add Photo",
                    systemImage: "photo.badge.plus",
                    availability: .available,
                    help: "Add a photo for this table"
                )
            ]
            switch context.status {
            case .available, .inUse:
                actions.append(contentsOf: [
                    ActionDefinition(
                        id: markDisplayTableSoldID,
                        title: "Mark Sold",
                        systemImage: "tag",
                        availability: .available,
                        help: "Record this table as sold"
                    ),
                    ActionDefinition(
                        id: markDisplayTableBrokenID,
                        title: "Mark Broken",
                        systemImage: "exclamationmark.triangle",
                        availability: .available,
                        help: "Record this table as broken"
                    ),
                    ActionDefinition(
                        id: markDisplayTableRetiredID,
                        title: "Mark Retired",
                        systemImage: "archivebox",
                        availability: .available,
                        help: "Retire this table from active use"
                    )
                ])
            case .sold, .broken, .retired:
                actions.append(
                    ActionDefinition(
                        id: returnDisplayTableToAvailableID,
                        title: "Return to Available",
                        systemImage: "arrow.uturn.backward",
                        availability: .available,
                        help: "Reverse a mistaken status change"
                    )
                )
            case .none:
                break
            }
            actions.append(
                ActionDefinition(
                    id: deleteDisplayTableID,
                    title: "Delete Table",
                    systemImage: "trash",
                    availability: .available,
                    help: "Remove a mistaken or duplicate record"
                )
            )
            return actions
        }
    }

    /// Yamadori workspace — Add Yamadori always (except Edit Mode).
    private static func projectsActions(_ context: ProjectsContext) -> [ActionDefinition] {
        var actions: [ActionDefinition] = [
            ActionDefinition(
                id: newProjectID,
                title: "New Project",
                systemImage: "plus",
                availability: .available,
                help: "Create a design / copy / forest project"
            )
        ]
        guard context.selectedProjectID != nil, context.isActive else { return actions }

        actions.append(
            ActionDefinition(
                id: moveProjectToTreeID,
                title: "Move to Tree",
                systemImage: "arrow.right.square",
                availability: context.canMoveToTree
                    ? .available
                    : .disabled(reason: "Link at least one tree first"),
                help: "Finish the project onto its linked tree(s)"
            )
        )
        actions.append(
            ActionDefinition(
                id: changeProjectStyleID,
                title: "Change Style",
                systemImage: "triangle",
                availability: .available,
                help: "Set the target bonsai style"
            )
        )
        actions.append(
            ActionDefinition(
                id: linkProjectTreeID,
                title: "Link Tree",
                systemImage: "link",
                availability: context.canLinkTree
                    ? .available
                    : .disabled(reason: "No more trees to link"),
                help: "Link another tree to this project"
            )
        )
        actions.append(
            ActionDefinition(
                id: addProjectInspirationPhotoID,
                title: "Add Inspiration",
                systemImage: "photo",
                availability: .available,
                help: "Add a reference photo (stays on the project)"
            )
        )
        actions.append(
            ActionDefinition(
                id: addProjectPhotoID,
                title: "Add Project Photo",
                systemImage: "camera",
                availability: .available,
                help: "Add a project photo (moves to the tree on Move to Tree)"
            )
        )
        actions.append(
            ActionDefinition(
                id: discardProjectID,
                title: "Discard Project",
                systemImage: "trash",
                availability: .available,
                help: "Move this project to Discarded"
            )
        )
        return actions
    }

    private static func yamadoriModuleActions(_ context: YamadoriContext) -> [ActionDefinition] {
        if context.interactionMode == .editing, context.selectedYamadoriID != nil {
            return yamadoriActions(context)
        }
        var actions = [addYamadoriAction()]
        actions.append(contentsOf: yamadoriActions(context))
        return actions
    }

    /// Seeds workspace — New Seed Batch + stage Actions when a batch is selected.
    private static func seedsActions(_ context: SeedsContext) -> [ActionDefinition] {
        var actions: [ActionDefinition] = [
            ActionDefinition(
                id: nurseryNewItemID,
                title: "New Seed Batch",
                systemImage: "leaf.arrow.triangle.circlepath",
                availability: .available,
                help: "Add a seed batch — same as New Seed Batch in Seed Work"
            )
        ]
        guard context.selectedBatchID != nil, let stage = context.stage else {
            return actions
        }

        actions.append(
            ActionDefinition(
                id: seedShowAllBatchesID,
                title: "All Batches",
                systemImage: "list.bullet",
                availability: .available,
                help: "Clear selection and show the batch list"
            )
        )

        if context.isEditing {
            actions.insert(
                ActionDefinition(
                    id: seedFinishEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Leave Edit Mode and keep changes"
                ),
                at: 0
            )
            actions.append(
                ActionDefinition(
                    id: seedDeleteBatchID,
                    title: "Delete Seed Batch",
                    systemImage: "trash",
                    availability: .available,
                    help: "Permanently remove this seed batch — not the same as Mark Failed"
                )
            )
            return actions
        }

        if stage.isActive {
            actions.append(
                ActionDefinition(
                    id: seedEditBatchID,
                    title: "Edit Seed Batch",
                    systemImage: "pencil",
                    availability: .available,
                    help: "Edit nickname, notes, source, and counts"
                )
            )
        }

        if stage == .planned {
            actions.append(contentsOf: [
                ActionDefinition(
                    id: seedStartStratificationID,
                    title: "Start Stratification",
                    systemImage: "thermometer.snowflake",
                    availability: .available,
                    help: "Begin stratification for this batch"
                ),
                ActionDefinition(
                    id: seedSkipToReadyToSowID,
                    title: "Skip to Ready to Sow",
                    systemImage: "forward.fill",
                    availability: .available,
                    help: "Skip stratification and mark ready to sow"
                )
            ])
        }
        if stage == .stratifying {
            actions.append(contentsOf: [
                ActionDefinition(
                    id: seedCompleteCurrentPhaseID,
                    title: "Complete Current Phase",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Finish the current treatment phase"
                ),
                ActionDefinition(
                    id: seedChangeTimeID,
                    title: "Change Time…",
                    systemImage: "calendar",
                    availability: .available,
                    help: "Set how many days this phase should run"
                ),
                ActionDefinition(
                    id: seedExtendPhaseID,
                    title: "Extend Phase +7 Days",
                    systemImage: "calendar.badge.plus",
                    availability: .available,
                    help: "Extend the current treatment by seven days"
                )
            ])
        }
        if stage == .readyToSow || stage == .stratifying {
            actions.append(
                ActionDefinition(
                    id: seedRecordSowingID,
                    title: "Record Sowing",
                    systemImage: "leaf",
                    availability: .available,
                    help: "Record that seeds were sown"
                )
            )
        }
        if stage == .sown || stage == .germinating {
            actions.append(
                ActionDefinition(
                    id: seedRecordGerminationID,
                    title: "Record Germination",
                    systemImage: "sparkles",
                    availability: .available,
                    help: "Record germination counts"
                )
            )
        }
        if stage == .germinating || stage == .seedling || stage == .developing {
            actions.append(contentsOf: [
                ActionDefinition(
                    id: seedUpdateSurvivalID,
                    title: "Update Survival",
                    systemImage: "heart.text.square",
                    availability: .available,
                    help: "Update surviving seedling count"
                ),
                ActionDefinition(
                    id: seedSeparateSeedlingsID,
                    title: "Separate Seedlings",
                    systemImage: "arrow.triangle.branch",
                    availability: .available,
                    help: "Record seedling separation"
                )
            ])
        }
        if context.canCreateTrees {
            actions.append(
                ActionDefinition(
                    id: seedCreateTreesID,
                    title: "Create Trees",
                    systemImage: "tree",
                    availability: .available,
                    help: "Create Tree records from selected seedlings"
                )
            )
        }
        actions.append(
            ActionDefinition(
                id: seedMarkFailedID,
                title: "Mark Failed",
                systemImage: "xmark.circle",
                availability: .available,
                help: "Mark this seed batch as failed"
            )
        )
        actions.append(
            ActionDefinition(
                id: seedDeleteBatchID,
                title: "Delete Seed Batch",
                systemImage: "trash",
                availability: .available,
                help: "Permanently remove this seed batch — not the same as Mark Failed"
            )
        )
        return actions
    }

    private static func collectionsActions(_ context: CollectionsContext) -> [ActionDefinition] {
        switch context.interactionMode {
        case .editing:
            return [
                ActionDefinition(
                    id: finishCollectionEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Leave Edit Mode"
                )
            ]
        case .viewing:
            var actions: [ActionDefinition] = [
                ActionDefinition(
                    id: newCollectionID,
                    title: "Add Collection",
                    systemImage: "plus.square.on.square",
                    availability: .available,
                    help: "Create an organizational group of trees"
                )
            ]
            guard context.selectedCollectionID != nil else { return actions }

            if context.selectedCollectionIsManual {
                actions.append(
                    ActionDefinition(
                        id: addTreeToCollectionID,
                        title: "Add Existing Tree",
                        systemImage: "leaf",
                        availability: .available,
                        help: "Add existing trees to this collection"
                    )
                )
                actions.append(
                    ActionDefinition(
                        id: editCollectionID,
                        title: "Edit Collection",
                        systemImage: "pencil",
                        availability: .available,
                        help: "Edit this collection’s name, description, icon, and color"
                    )
                )
                actions.append(
                    ActionDefinition(
                        id: deleteCollectionID,
                        title: "Delete Collection",
                        systemImage: "trash",
                        availability: .available,
                        help: "Remove this collection. Trees stay in the library."
                    )
                )
            }
            return actions
        }
    }

    private static func treesActions(_ context: TreesContext) -> [ActionDefinition] {
        guard context.selectedTreeID != nil else { return [] }

        switch context.interactionMode {
        case .editing:
            return [
                ActionDefinition(
                    id: cancelTreeEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Leave Edit Mode"
                )
            ]
        case .viewing:
            var actions: [ActionDefinition] = []

            // Tree — identity / membership / record
            actions.append(ActionDefinition.sectionHeader(id: "context.trees.section.tree", title: "Tree"))
            if context.isYamadoriNursery {
                actions.append(
                    ActionDefinition(
                        id: transferYamadoriToTreeID,
                        title: "Move to My Trees",
                        systemImage: "arrow.right.square",
                        availability: .available,
                        help: "Graduate this Yamadori Tree to My Trees with a new Bonsai Name"
                    )
                )
            }
            if context.isInCare {
                actions.append(
                    ActionDefinition(
                        id: editTreeID,
                        title: "Edit Tree",
                        systemImage: "pencil",
                        availability: .available,
                        help: "Edit this tree’s details"
                    )
                )
                actions.append(
                    ActionDefinition(
                        id: duplicateTreeID,
                        title: "Duplicate Tree Info",
                        systemImage: "plus.square.on.square",
                        availability: .available,
                        help: "New Bonsai Name; botanics, placement, pot, and acquisition from this tree"
                    )
                )
            }
            if !context.isInCare {
                actions.append(
                    ActionDefinition(
                        id: editTreeID,
                        title: "Edit Disposal",
                        systemImage: "pencil",
                        availability: .available,
                        help: "Edit disposal date, outcome, cause, and sale details"
                    )
                )
                actions.append(
                    ActionDefinition(
                        id: returnToCareID,
                        title: "Return to My Trees",
                        systemImage: "arrow.uturn.backward",
                        availability: .available,
                        help: "Clear disposal and put this tree back in My Trees"
                    )
                )
            }
            if context.isFavorite {
                actions.append(
                    ActionDefinition(
                        id: removeFromFavoriteTreesID,
                        title: "Remove from Favorite Trees",
                        systemImage: "star.slash",
                        availability: .available,
                        help: "Remove this tree from Favorite Trees"
                    )
                )
            } else {
                actions.append(
                    ActionDefinition(
                        id: addToFavoriteTreesID,
                        title: "Add to Favorite Trees",
                        systemImage: "star",
                        availability: .available,
                        help: "Add this tree to Favorite Trees"
                    )
                )
            }

            // Register — work / measurement / photo (in care only)
            if context.isInCare {
                actions.append(ActionDefinition.separator(id: "context.trees.sep.register"))
                actions.append(ActionDefinition.sectionHeader(id: "context.trees.section.register", title: "Register"))
                actions.append(contentsOf: [
                    ActionDefinition(
                        id: addActivityID,
                        title: "Add Work",
                        systemImage: "plus",
                        availability: .available,
                        help: "Register completed work on this tree"
                    ),
                    ActionDefinition(
                        id: addMeasurementID,
                        title: "Add Measurement",
                        systemImage: "ruler",
                        availability: .available,
                        help: "Record a dated measurement session for this tree"
                    ),
                    ActionDefinition(
                        id: addImageID,
                        title: "Add Photo",
                        systemImage: "photo.badge.plus",
                        availability: .available,
                        help: "Add a photo for this tree"
                    ),
                    ActionDefinition(
                        id: addJournalID,
                        title: "Add Journal",
                        systemImage: "book",
                        availability: .available,
                        help: "Add a dated journal note for this tree"
                    )
                ])
            }

            // Navigate
            actions.append(ActionDefinition.separator(id: "context.trees.sep.navigate"))
            actions.append(ActionDefinition.sectionHeader(id: "context.trees.section.navigate", title: "Navigate"))
            if !context.isTreeWorkspaceWindow {
                actions.append(
                    ActionDefinition(
                        id: openTreeWorkspaceID,
                        title: "Open Tree Workspace",
                        systemImage: "macwindow",
                        availability: .available,
                        help: "Open this tree in its own Workspace window"
                    )
                )
            }
            actions.append(contentsOf: [
                openBonsAIAction(),
                ActionDefinition(
                    id: viewTreeHistoryID,
                    title: "View Tree History",
                    systemImage: "doc.text",
                    availability: .available,
                    help: "View and print the assembled history for this tree"
                ),
                ActionDefinition(
                    id: showOnMapID,
                    title: "Show on Map",
                    systemImage: "map",
                    availability: .available,
                    help: "Open the Garden map at this tree’s Location"
                ),
                ActionDefinition(
                    id: viewImagesID,
                    title: "View Photos",
                    systemImage: "photo.on.rectangle.angled",
                    availability: .available,
                    help: "Open Photos in Media for this tree"
                )
            ])

            // Destructive last
            actions.append(ActionDefinition.separator(id: "context.trees.sep.delete"))
            actions.append(
                ActionDefinition(
                    id: deleteTreeID,
                    title: "Delete Tree",
                    systemImage: "trash",
                    availability: .available,
                    help: "Remove a mistaken or duplicate record — not for sold, gifted, dead, or lost trees"
                )
            )
            return actions
        }
    }

    private static func potsActions(_ context: PotsContext) -> [ActionDefinition] {
        guard context.selectedPotID != nil else { return [] }

        switch context.interactionMode {
        case .editing:
            return [
                ActionDefinition(
                    id: cancelPotEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Leave Edit Mode"
                )
            ]
        case .viewing:
            var actions: [ActionDefinition] = [
                ActionDefinition(
                    id: editPotID,
                    title: "Edit Pot",
                    systemImage: "pencil",
                    availability: .available,
                    help: "Edit this pot's details"
                ),
                ActionDefinition(
                    id: addPotImageID,
                    title: "Add Photo",
                    systemImage: "photo.badge.plus",
                    availability: .available,
                    help: "Add a photo for this pot"
                )
            ]
            switch context.status {
            case .available, .reserved, .inUse:
                actions.append(contentsOf: [
                    ActionDefinition(
                        id: markPotSoldID,
                        title: "Mark Sold",
                        systemImage: "tag",
                        availability: .available,
                        help: "Record this pot as sold"
                    ),
                    ActionDefinition(
                        id: markPotBrokenID,
                        title: "Mark Broken",
                        systemImage: "exclamationmark.triangle",
                        availability: .available,
                        help: "Record this pot as broken"
                    ),
                    ActionDefinition(
                        id: markPotRetiredID,
                        title: "Mark Retired",
                        systemImage: "archivebox",
                        availability: .available,
                        help: "Retire this pot from active use"
                    )
                ])
            case .sold, .broken, .retired:
                actions.append(
                    ActionDefinition(
                        id: returnPotToAvailableID,
                        title: "Return to Available",
                        systemImage: "arrow.uturn.backward",
                        availability: .available,
                        help: "Reverse a mistaken status change"
                    )
                )
            case .none:
                break
            }
            actions.append(
                ActionDefinition(
                    id: deletePotID,
                    title: "Delete Pot",
                    systemImage: "trash",
                    availability: .available,
                    help: "Remove a mistaken or duplicate record — not for sold, broken, or retired pots"
                )
            )
            return actions
        }
    }

    private static func yamadoriActions(_ context: YamadoriContext) -> [ActionDefinition] {
        guard context.selectedYamadoriID != nil else { return [] }

        switch context.interactionMode {
        case .editing:
            return [
                ActionDefinition(
                    id: cancelYamadoriEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Leave Edit Mode (changes auto-save)"
                )
            ]
        case .viewing:
            if let _ = context.selectedYamadoriFindID {
                return yamadoriFindActions(status: context.status)
            }
            return [
                ActionDefinition(
                    id: editYamadoriID,
                    title: "Edit Yamadori",
                    systemImage: "pencil",
                    availability: .available,
                    help: "Edit this trip"
                ),
                ActionDefinition(
                    id: addYamadoriFindID,
                    title: "Add Find",
                    systemImage: "plus.circle",
                    availability: .available,
                    help: "Add another Find on this trip"
                ),
                ActionDefinition(
                    id: deleteYamadoriID,
                    title: "Delete Yamadori",
                    systemImage: "trash",
                    availability: .available,
                    help: "Delete this trip and all Finds on it"
                )
            ]
        }
    }

    private static func yamadoriFindActions(status: YamadoriStatus?) -> [ActionDefinition] {
        var actions: [ActionDefinition] = [
            ActionDefinition(
                id: editYamadoriID,
                title: "Edit Find",
                systemImage: "pencil",
                availability: .available,
                help: "Edit this Find"
            ),
            ActionDefinition(
                id: duplicateYamadoriFindID,
                title: "Duplicate Find",
                systemImage: "plus.square.on.square",
                availability: .available,
                help: "Copy this Find onto new Finds with new YAM codes (no photos)"
            ),
            ActionDefinition(
                id: addYamadoriObservationID,
                title: "Add Observation",
                systemImage: "text.badge.plus",
                availability: .available,
                help: "Add a field or recovery observation"
            ),
            ActionDefinition(
                id: addYamadoriImageID,
                title: "Add Photo",
                systemImage: "photo.badge.plus",
                availability: .available,
                help: "Add a photo to this Find"
            )
        ]

        if let status {
            if status.isUncollected {
                actions.append(
                    ActionDefinition(
                        id: markYamadoriCollectedID,
                        title: "Mark Collected",
                        systemImage: "checkmark.seal",
                        availability: .available,
                        help: "Create a Yamadori Tree with the YAM code"
                    )
                )
            }
            if status.canTransferToTree || status == .transferred {
                actions.append(
                    ActionDefinition(
                        id: transferYamadoriToTreeID,
                        title: "Move to My Trees",
                        systemImage: "arrow.right.square",
                        availability: .available,
                        help: "Graduate this Yamadori Tree to My Trees with a new Bonsai Name"
                    )
                )
            }
            if !status.isClosed {
                actions.append(
                    ActionDefinition(
                        id: abandonYamadoriID,
                        title: "Abandon",
                        systemImage: "xmark.circle",
                        availability: .available,
                        help: "Mark this Find as abandoned"
                    )
                )
            }
            if status == .abandoned {
                actions.append(
                    ActionDefinition(
                        id: archiveYamadoriID,
                        title: "Archive",
                        systemImage: "archivebox",
                        availability: .available,
                        help: "Archive this abandoned Find"
                    )
                )
            }
        }

        actions.append(
            ActionDefinition(
                id: deleteYamadoriID,
                title: "Delete Find",
                systemImage: "trash",
                availability: .available,
                help: "Permanently delete this Find"
            )
        )
        return actions
    }

    private static func vegetativeActions(
        _ context: VegetativePropagationContext,
        kind: NurseryPropagationKind
    ) -> [ActionDefinition] {
        guard context.selectedProjectID != nil else { return [] }
        var actions: [ActionDefinition] = [
            ActionDefinition(
                id: showAllNurseryProjectsID,
                title: "All \(kind.title)",
                systemImage: "list.bullet",
                availability: .available,
                help: "Return to the \(kind.title) list"
            ),
            ActionDefinition(
                id: editNurseryPropagationID,
                title: "Edit \(kind.singularTitle)",
                systemImage: "pencil",
                availability: .available,
                help: "Edit quantity, identity, parent tree, location, and notes"
            )
        ]
        if context.canAdvance {
            actions.append(
                ActionDefinition(
                    id: nurseryAdvanceStageID,
                    title: context.advanceTitle,
                    systemImage: "arrow.triangle.2.circlepath",
                    availability: .available,
                    help: "Advance this \(kind.singularTitle) to the next stage"
                )
            )
        }
        if context.canTransfer {
            actions.append(
                ActionDefinition(
                    id: nurseryTransferToTreeID,
                    title: context.transferTitle,
                    systemImage: "leaf",
                    availability: .available,
                    help: "Create tree(s) from this \(kind.singularTitle)"
                )
            )
        }
        if context.isActive {
            actions.append(
                ActionDefinition(
                    id: nurseryMarkFailedID,
                    title: "Mark Failed",
                    systemImage: "xmark.circle",
                    availability: .available,
                    help: "Mark this \(kind.singularTitle) as failed"
                )
            )
        }
        actions.append(
            ActionDefinition(
                id: nurseryDeleteID,
                title: "Delete \(kind.singularTitle)",
                systemImage: "trash",
                availability: .available,
                help: "Permanently delete this \(kind.singularTitle)"
            )
        )
        return actions
    }

    private static func fieldTreeActions(_ context: FieldTreeContext) -> [ActionDefinition] {
        guard context.selectedProjectID != nil else { return [] }
        switch context.interactionMode {
        case .editing:
            return [
                ActionDefinition(
                    id: finishFieldTreeEditID,
                    title: "Finish",
                    systemImage: "checkmark.circle",
                    availability: .available,
                    help: "Leave Edit Mode"
                )
            ]
        case .viewing:
            var actions: [ActionDefinition] = [
                ActionDefinition(
                    id: editFieldTreeID,
                    title: "Edit Field Tree",
                    systemImage: "pencil",
                    availability: .available,
                    help: "Edit planting date, species, cultivar, location, and notes"
                ),
                ActionDefinition(
                    id: addFieldTreeTaskID,
                    title: "Add Task",
                    systemImage: "checklist",
                    availability: .available,
                    help: "Create a Task linked to this Field Tree"
                )
            ]
            if context.canTransfer {
                actions.append(
                    ActionDefinition(
                        id: nurseryTransferToTreeID,
                        title: "Generate Tree…",
                        systemImage: "leaf",
                        availability: .available,
                        help: "Generate a tree from this Field Tree when ready for excavation"
                    )
                )
            }
            if context.isActive {
                actions.append(
                    ActionDefinition(
                        id: nurseryMarkFailedID,
                        title: "Mark Failed",
                        systemImage: "xmark.circle",
                        availability: .available,
                        help: "Mark this Field Tree as failed"
                    )
                )
            }
            return actions
        }
    }
}
