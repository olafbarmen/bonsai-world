//
//  LibraryRestoreSection.swift
//  Bonsai World
//
//  Sections a grower can include when loading a full library ZIP.
//  Default: everything on; uncheck to keep the open library’s copy of that area.
//

import Foundation

enum LibraryRestoreSection: String, CaseIterable, Identifiable, Hashable, Sendable {
    case trees
    case yamadori
    case collections
    case locations
    case gardensAndProfile
    case images
    case pots
    case seedsAndNursery
    case tasksSchedulesWork
    case referenceAndBotanical
    case soilAndInventory
    case potBrands
    case mediaAndKnowledge
    case measurements

    var id: String { rawValue }

    var title: String {
        switch self {
        case .trees: "Trees"
        case .yamadori: "Yamadori"
        case .collections: "Collections"
        case .locations: "Locations"
        case .gardensAndProfile: "Garden & profile"
        case .images: "Images"
        case .pots: "Pots"
        case .seedsAndNursery: "Seeds, cuttings & air layers"
        case .tasksSchedulesWork: "Tasks, schedules & work"
        case .referenceAndBotanical: "Reference Data & botanical lists"
        case .soilAndInventory: "Soil & inventory stock"
        case .potBrands: "Pot brands & makers"
        case .mediaAndKnowledge: "Media & knowledge"
        case .measurements: "Tree measurements"
        }
    }

    /// Package-relative files copied when this section is included.
    var relativeFiles: [String] {
        switch self {
        case .trees:
            [
                LibraryPackageLayout.treesFileName,
                LibraryPackageLayout.treesCatalogZipFileName,
                LibraryPackageLayout.catalogSyncStampFileName,
                LibraryPackageLayout.bonsaiNameSequencesFileName,
                LibraryPackageLayout.treePhotoIndexFileName,
                LibraryPackageLayout.treePhotoSSOTStateFileName,
                BonsaiWorldICloudLibrary.writerLeaseRelativePath,
            ]
        case .yamadori:
            [LibraryPackageLayout.yamadoriFileName]
        case .collections:
            [LibraryPackageLayout.collectionsFileName]
        case .locations:
            [LibraryPackageLayout.locationsFileName]
        case .gardensAndProfile:
            [
                LibraryPackageLayout.gardensFileName,
                LibraryPackageLayout.userProfileFileName,
            ]
        case .images:
            [
                LibraryPackageLayout.imagesCatalogFileName,
                LibraryPackageLayout.imagesPresentationsFileName,
            ]
        case .pots:
            [LibraryPackageLayout.potsFileName]
        case .seedsAndNursery:
            [
                LibraryPackageLayout.seedBatchesFileName,
                LibraryPackageLayout.nurseryPropagationProjectsFileName,
            ]
        case .tasksSchedulesWork:
            [
                LibraryPackageLayout.tasksFileName,
                LibraryPackageLayout.schedulesFileName,
                LibraryPackageLayout.workFileName,
                LibraryPackageLayout.journalFileName,
            ]
        case .referenceAndBotanical:
            [
                LibraryPackageLayout.referenceCatalogFileName,
                LibraryPackageLayout.botanicalCatalogFileName,
            ]
        case .soilAndInventory:
            [
                LibraryPackageLayout.soilStockFileName,
                LibraryPackageLayout.soilMixesFileName,
                LibraryPackageLayout.inventoryStockFileName,
            ]
        case .potBrands:
            [LibraryPackageLayout.potBrandsFileName]
        case .mediaAndKnowledge:
            [
                LibraryPackageLayout.mediaLibraryFileName,
                LibraryPackageLayout.knowledgeResourcesFileName,
                LibraryPackageLayout.simpleCatalogFileName,
            ]
        case .measurements:
            [LibraryPackageLayout.treeMeasurementHistoryFileName]
        }
    }

    /// Package-relative folders replaced when this section is included.
    var relativeFolders: [String] {
        switch self {
        case .images:
            [
                LibraryPackageLayout.imagesOriginals,
                LibraryPackageLayout.imagesHero,
                LibraryPackageLayout.imagesThumbnails,
                LibraryPackageLayout.imagesPreviews,
            ]
        default:
            []
        }
    }
}
