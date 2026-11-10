//
//  MobileLibraryRestoreSection.swift
//  Bonsai World
//
//  Same restore sections as Mac LibraryRestoreSection (titles + paths).
//

import Foundation

enum MobileLibraryRestoreSection: String, CaseIterable, Identifiable, Hashable, Sendable {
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

    var relativeFiles: [String] {
        switch self {
        case .trees:
            [
                MobileLibraryPackageLayout.treesFileName,
                MobileLibraryPackageLayout.treesCatalogZipFileName,
                MobileLibraryPackageLayout.catalogSyncStampFileName,
                MobileLibraryPackageLayout.bonsaiNameSequencesFileName,
                MobileLibraryPackageLayout.treePhotoIndexFileName,
                MobileLibraryPackageLayout.treePhotoSSOTStateFileName,
                BonsaiWorldICloudLibrary.writerLeaseRelativePath,
            ]
        case .yamadori:
            [MobileLibraryPackageLayout.yamadoriFileName]
        case .collections:
            [MobileLibraryPackageLayout.collectionsFileName]
        case .locations:
            [MobileLibraryPackageLayout.locationsFileName]
        case .gardensAndProfile:
            [
                MobileLibraryPackageLayout.gardensFileName,
                MobileLibraryPackageLayout.userProfileFileName,
            ]
        case .images:
            [
                MobileLibraryPackageLayout.imagesCatalogFileName,
                MobileLibraryPackageLayout.imagesPresentationsFileName,
            ]
        case .pots:
            [MobileLibraryPackageLayout.potsFileName]
        case .seedsAndNursery:
            [
                MobileLibraryPackageLayout.seedBatchesFileName,
                MobileLibraryPackageLayout.nurseryPropagationProjectsFileName,
            ]
        case .tasksSchedulesWork:
            [
                MobileLibraryPackageLayout.tasksFileName,
                MobileLibraryPackageLayout.schedulesFileName,
                MobileLibraryPackageLayout.workFileName,
                MobileLibraryPackageLayout.journalFileName,
            ]
        case .referenceAndBotanical:
            [
                MobileLibraryPackageLayout.referenceCatalogFileName,
                MobileLibraryPackageLayout.botanicalCatalogFileName,
            ]
        case .soilAndInventory:
            [
                MobileLibraryPackageLayout.soilStockFileName,
                MobileLibraryPackageLayout.soilMixesFileName,
                MobileLibraryPackageLayout.inventoryStockFileName,
            ]
        case .potBrands:
            [MobileLibraryPackageLayout.potBrandsFileName]
        case .mediaAndKnowledge:
            [
                MobileLibraryPackageLayout.mediaLibraryFileName,
                MobileLibraryPackageLayout.knowledgeResourcesFileName,
                MobileLibraryPackageLayout.simpleCatalogFileName,
            ]
        case .measurements:
            [MobileLibraryPackageLayout.treeMeasurementHistoryFileName]
        }
    }

    var relativeFolders: [String] {
        switch self {
        case .images:
            [
                MobileLibraryPackageLayout.imagesOriginals,
                MobileLibraryPackageLayout.imagesHero,
                MobileLibraryPackageLayout.imagesThumbnails,
                MobileLibraryPackageLayout.imagesPreviews,
            ]
        default:
            []
        }
    }
}
