//
//  Bonsai_HubApp.swift
//  Bonsai World
//

import AppKit
import SwiftUI

@main
struct Bonsai_HubApp: App {
    @NSApplicationDelegateAdaptor(BonsaiHubQuitDelegate.self) private var quitDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState: AppState
    @State private var appSettings: AppSettings
    @State private var treeListColumnConfiguration: TreeListColumnConfiguration
    @State private var userProfile: UserProfileStore
    @State private var previewData: PreviewData
    @State private var referencePreviewData: ReferencePreviewData
    @State private var referenceDataService: ReferenceDataService
    @State private var referenceDataManager: ReferenceDataManager
    @State private var botanicalService: BotanicalService
    @State private var storageService: StorageService
    @State private var libraryService: LibraryService
    @State private var imageService: ImageService
    @State private var galleryService: GalleryService
    @State private var imageImportService: ImageImportService
    @State private var treeService: TreeService
    @State private var libraryCloudSyncEngine: LibraryCloudSyncEngine
    @State private var macLibraryCloudSyncApplier: MacLibraryCloudSyncApplier
    @State private var potService: PotService
    @State private var displayTableService: DisplayTableService
    @State private var greenhouseService: GreenhouseService
    @State private var yamadoriService: YamadoriService
    @State private var treeProjectService: TreeProjectService
    @State private var seedStratificationCatalog: SeedStratificationCatalogService
    @State private var seedBatchService: SeedBatchService
    @State private var nurseryPropagationService: NurseryPropagationService
    @State private var mediaLibraryService: MediaLibraryService
    @State private var knowledgeResourceService: KnowledgeResourceService
    @State private var simpleCatalogService: SimpleCatalogService
    @State private var economyLedgerService: EconomyLedgerService
    @State private var soilStockService: SoilStockService
    @State private var inventoryStockService: InventoryStockService
    @State private var measurementHistory: TreeMeasurementHistoryStore
    @State private var workService: WorkService
    @State private var journalService: JournalService
    @State private var taskService: TaskService
    @State private var growingIntelligence: GrowingIntelligenceService
    @State private var weatherService: WeatherService
    @State private var telldusService: TelldusService
    @State private var rainPointService: RainPointService
    @State private var photoIndexStore: TreePhotoIndexStore
    @State private var bonsaiNameSequenceStore: BonsaiNameSequenceStore
    @State private var careNotificationService: CareNotificationService
    @State private var winterCareService: WinterCareService
    @State private var springCareService: SpringCareService
    @State private var greenhouseCareService: GreenhouseCareService
    @State private var fertilizerBagsService: FertilizerBagsService
    @State private var repottingCareService: RepottingCareService
    @State private var speciesCareService: SpeciesCareService
    @State private var seasonalPrepService: SeasonalPrepService
    /// Grower dismissed “no trees” for this empty session. Cleared when trees appear.
    @State private var isEmptyTreesChoicePresented = false
    @State private var isLibraryBackupReminderPresented = false
    @State private var didOfferLibraryBackupReminderThisSession = false

    init() {
        // Before any window restores: drop mangled SwiftUI frame keys that
        // locked height ≈ screen (cannot drag down / snaps to top).
        MainWindowFrameHygiene.clearLegacyAutosavedFrames()

        let previewData = PreviewData()
        let referencePreviewData = ReferencePreviewData()
        let storage = StorageService.shared
        let library = LibraryService(storage: storage)
        // Open last/default library when valid; otherwise First Launch Wizard.
        library.resolveLaunchLibrary()

        let imageCatalog = ImagePreviewData(storage: storage)
        let photoIndex = TreePhotoIndexStore(storage: storage)
        let bonsaiNameSequences = BonsaiNameSequenceStore(
            storage: storage,
            libraryPersistenceEnabled: library.isLibraryReady
        )
        let measurementHistory = TreeMeasurementHistoryStore(storage: storage)
        let treeService = Self.makeTreeService(
            previewData: previewData,
            storage: storage,
            libraryReady: library.isLibraryReady,
            photoIndex: photoIndex,
            bonsaiNameSequences: bonsaiNameSequences
        )
        treeService.repairBotanicalIdentity(
            genera: referencePreviewData.genus,
            species: referencePreviewData.species,
            cultivars: referencePreviewData.cultivars
        )
        treeService.reconcileMeasurementDimensions(using: measurementHistory)
        _ = TreeStageMigrationService.migrateIfNeeded(
            treeService: treeService,
            referencePreviewData: referencePreviewData
        )
        let gardenRepository = Self.makeGardenRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let locationRepository = Self.makeLocationRepository(
            storage: storage,
            libraryReady: library.isLibraryReady,
            referencePreviewData: referencePreviewData
        )
        let potBrandRepository = Self.makePotBrandRepository(
            storage: storage,
            libraryReady: library.isLibraryReady,
            referencePreviewData: referencePreviewData
        )

        let referenceDataService = ReferenceDataService(previewData: referencePreviewData)
        let userProfile = UserProfileStore(gardenRepository: gardenRepository)
        if library.isLibraryReady {
            userProfile.attachLibraryProfileStorage(storage)
        }

        let appSettings = AppSettings()
        if library.isLibraryReady {
            appSettings.attachLibrarySettingsStorage(storage)
            SeasonalAlertPreferences.packagePersistence = .init(
                load: {
                    guard let data = try? storage.loadPackageFile(
                        relativePath: LibraryPackageLayout.seasonalAlertsFileName
                    ) else { return nil }
                    return try? JSONDecoder().decode(SeasonalAlertsFile.self, from: data)
                },
                save: { file in
                    guard let data = try? JSONEncoder().encode(file) else { return }
                    try? storage.savePackageFile(
                        relativePath: LibraryPackageLayout.seasonalAlertsFileName,
                        data: data,
                        allowEmptyOverwrite: true
                    )
                }
            )
            SeasonalAlertPreferences.loadFromPackageIfPresent()
            SeasonalAlertPreferences.persistToPackage()
            if let root = storage.libraryPackageRootURL {
                try? LibrarySafetyBackupService.writeDailyCatalogSnapshotIfNeeded(libraryRootURL: root)
            }
        }
        _appState = State(initialValue: AppState())
        _userProfile = State(initialValue: userProfile)
        _appSettings = State(initialValue: appSettings)
        _treeListColumnConfiguration = State(initialValue: TreeListColumnConfiguration())
        _previewData = State(initialValue: previewData)
        _referencePreviewData = State(initialValue: referencePreviewData)
        _referenceDataService = State(initialValue: referenceDataService)
        let referenceDataManager = ReferenceDataManager(
            store: referencePreviewData,
            locationRepository: locationRepository,
            potBrandRepository: potBrandRepository
        )
        if library.isLibraryReady {
            referenceDataManager.attachLibrarySoilMixRepository(
                LibrarySoilMixRepository(storage: storage)
            )
            referenceDataManager.attachLibraryReferenceCatalogRepository(
                LibraryReferenceCatalogRepository(storage: storage)
            )
            _ = TreeStageMigrationService.migrateDevelopmentStagesIfNeeded(
                treeService: treeService,
                referencePreviewData: referencePreviewData,
                persistCatalog: {
                    referenceDataManager.flushReferenceCatalogToOpenLibrary()
                }
            )
        }
        _referenceDataManager = State(initialValue: referenceDataManager)
        let botanicalService = BotanicalService(store: referencePreviewData)
        if library.isLibraryReady {
            botanicalService.attachLibraryBotanicalCatalogRepository(
                LibraryBotanicalCatalogRepository(storage: storage)
            )
        }
        _botanicalService = State(initialValue: botanicalService)
        _storageService = State(initialValue: storage)
        _libraryService = State(initialValue: library)
        let imageService = ImageService(storage: storage, previewData: imageCatalog)
        imageService.startMissingImageRetries()
        _imageService = State(initialValue: imageService)
        _imageImportService = State(
            initialValue: ImageImportService(storage: storage, imageCatalog: imageCatalog)
        )
        let cloudSyncEngine = LibraryCloudSyncEngine()
        let cloudSyncApplier = MacLibraryCloudSyncApplier(
            treeService: treeService,
            imageCatalog: imageCatalog,
            storage: storage,
            syncEngine: cloudSyncEngine,
            userProfile: userProfile,
            referenceData: referenceDataManager
        )
        treeService.cloudSyncApplier = cloudSyncApplier
        userProfile.cloudSyncApplier = cloudSyncApplier
        referenceDataManager.cloudSyncApplier = cloudSyncApplier
        _treeService = State(initialValue: treeService)
        _libraryCloudSyncEngine = State(initialValue: cloudSyncEngine)
        _macLibraryCloudSyncApplier = State(initialValue: cloudSyncApplier)
        let potRepository = Self.makePotRepository(storage: storage, libraryReady: library.isLibraryReady)
        let potService = PotService(repository: potRepository, treeService: treeService)
        potService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(potService: potService)
        _potService = State(initialValue: potService)
        let displayTableRepository = Self.makeDisplayTableRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let displayTableService = DisplayTableService(
            repository: displayTableRepository,
            treeService: treeService
        )
        _displayTableService = State(initialValue: displayTableService)
        let greenhouseRepository = Self.makeGreenhouseRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let greenhouseService = GreenhouseService(
            repository: greenhouseRepository,
            referenceDataManager: referenceDataManager,
            treeService: treeService
        )
        if library.isLibraryReady {
            _ = greenhouseService.restoreGreenhousesFromLocationsForManualCleanupIfNeeded()
        }
        _greenhouseService = State(initialValue: greenhouseService)
        let yamadoriRepository = Self.makeYamadoriRepository(storage: storage, libraryReady: library.isLibraryReady)
        let yamadoriService = YamadoriService(repository: yamadoriRepository, treeService: treeService)
        yamadoriService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(yamadoriService: yamadoriService)
        _yamadoriService = State(initialValue: yamadoriService)
        let treeProjectRepository = Self.makeTreeProjectRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let treeProjectService = TreeProjectService(
            repository: treeProjectRepository,
            treeService: treeService,
            referenceData: referenceDataService
        )
        treeProjectService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(treeProjectService: treeProjectService)
        _treeProjectService = State(initialValue: treeProjectService)
        let seedStratificationCatalog = SeedStratificationCatalogService()
        _seedStratificationCatalog = State(initialValue: seedStratificationCatalog)
        _measurementHistory = State(initialValue: measurementHistory)
        _photoIndexStore = State(initialValue: photoIndex)
        _bonsaiNameSequenceStore = State(initialValue: bonsaiNameSequences)
        let workRepository = Self.makeWorkRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let workService = WorkService(referenceData: referenceDataService, workRepository: workRepository)
        workService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(workService: workService)
        _workService = State(initialValue: workService)
        let journalRepository = Self.makeJournalRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let journalService = JournalService(journalRepository: journalRepository)
        journalService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(journalService: journalService)
        _journalService = State(initialValue: journalService)
        let taskRepository = Self.makeTaskRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let scheduleRepository = Self.makeScheduleRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let taskService = TaskService(
            referenceData: referenceDataService,
            workService: workService,
            treeService: treeService,
            botanicalService: botanicalService,
            taskRepository: taskRepository,
            scheduleRepository: scheduleRepository
        )
        taskService.attachPotService(potService)
        taskService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(taskService: taskService)
        if library.isLibraryReady {
            cloudSyncApplier.start()
            Self.markP1CloudSyncActiveIfNeeded(storage: storage)
        }
        _taskService = State(initialValue: taskService)
        _winterCareService = State(
            initialValue: WinterCareService(
                treeService: treeService,
                taskService: taskService,
                workService: workService,
                appSettings: appSettings
            )
        )
        _springCareService = State(
            initialValue: SpringCareService(
                treeService: treeService,
                taskService: taskService,
                workService: workService,
                appSettings: appSettings
            )
        )
        _greenhouseCareService = State(
            initialValue: GreenhouseCareService(
                referenceData: referenceDataService,
                referenceDataManager: referenceDataManager,
                taskService: taskService,
                workService: workService,
                appSettings: appSettings
            )
        )
        _fertilizerBagsService = State(
            initialValue: FertilizerBagsService(
                treeService: treeService,
                taskService: taskService,
                workService: workService,
                appSettings: appSettings
            )
        )
        _repottingCareService = State(
            initialValue: RepottingCareService(
                treeService: treeService,
                taskService: taskService,
                workService: workService
            )
        )
        _seasonalPrepService = State(
            initialValue: SeasonalPrepService(
                taskService: taskService,
                workService: workService,
                referenceData: referenceDataService
            )
        )
        _speciesCareService = State(
            initialValue: SpeciesCareService(
                treeService: treeService,
                taskService: taskService
            )
        )
        let seedBatchRepository = Self.makeSeedBatchRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let seedBatchService = SeedBatchService(
            repository: seedBatchRepository,
            catalog: seedStratificationCatalog,
            treeService: treeService,
            taskService: taskService,
            referenceData: referenceDataService
        )
        seedBatchService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(seedBatchService: seedBatchService)
        if library.isLibraryReady {
            _ = seedBatchService.healMissingStratificationChecks()
        }
        _seedBatchService = State(initialValue: seedBatchService)
        let nurseryPropagationRepository = Self.makeNurseryPropagationRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let nurseryPropagationService = NurseryPropagationService(
            repository: nurseryPropagationRepository,
            treeService: treeService,
            referenceData: referenceDataService,
            taskService: taskService
        )
        nurseryPropagationService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(nurseryPropagationService: nurseryPropagationService)
        _nurseryPropagationService = State(initialValue: nurseryPropagationService)
        let mediaLibraryRepository = Self.makeMediaLibraryRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        _mediaLibraryService = State(
            initialValue: MediaLibraryService(repository: mediaLibraryRepository)
        )
        let knowledgeResourceRepository = Self.makeKnowledgeResourceRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        _knowledgeResourceService = State(
            initialValue: KnowledgeResourceService(repository: knowledgeResourceRepository)
        )
        let simpleCatalogRepository = Self.makeSimpleCatalogRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        _simpleCatalogService = State(
            initialValue: SimpleCatalogService(repository: simpleCatalogRepository)
        )
        let economyLedgerRepository = Self.makeEconomyLedgerRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        _economyLedgerService = State(
            initialValue: EconomyLedgerService(repository: economyLedgerRepository)
        )
        let soilStockRepository = Self.makeSoilStockRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let soilStockService = SoilStockService(
            repository: soilStockRepository,
            taskService: taskService,
            referenceData: referenceDataService
        )
        soilStockService.cloudSyncApplier = cloudSyncApplier
        cloudSyncApplier.attach(soilStockService: soilStockService)
        _soilStockService = State(initialValue: soilStockService)
        let inventoryStockRepository = Self.makeInventoryStockRepository(
            storage: storage,
            libraryReady: library.isLibraryReady
        )
        let inventoryStockService = InventoryStockService(repository: inventoryStockRepository)
        _inventoryStockService = State(initialValue: inventoryStockService)
        _galleryService = State(
            initialValue: GalleryService(
                imageService: imageService,
                treeService: treeService,
                yamadoriService: yamadoriService,
                potService: potService,
                soilStockService: soilStockService,
                inventoryStockService: inventoryStockService,
                userProfile: userProfile
            )
        )
        _growingIntelligence = State(
            initialValue: GrowingIntelligenceService(
                treeService: treeService,
                referenceData: referenceDataService,
                profile: userProfile
            )
        )
        let weatherService = WeatherService(profile: userProfile)
        weatherService.startAutoRefresh()
        _weatherService = State(initialValue: weatherService)
        let telldusService = TelldusService()
        telldusService.startAutoRefresh()
        _telldusService = State(initialValue: telldusService)
        let rainPointService = RainPointService()
        rainPointService.startAutoRefresh()
        _rainPointService = State(initialValue: rainPointService)
        _careNotificationService = State(
            initialValue: CareNotificationService(
                taskService: taskService,
                scheduler: MacCareNotificationScheduler()
            )
        )
    }

    /// Changes when Winter/Spring/Greenhouse Care scope or settings change — keeps system Tasks in sync.
    private var seasonalCareSyncToken: String {
        let treesKey = treeService.trees
            .map {
                "\($0.id.uuidString):\($0.placementStrategy.rawValue):\($0.seasonPlacement.rawValue):\($0.speciesID?.uuidString ?? ""):\($0.botanicalName):\($0.winterCareCompletedSteps.map(\.rawValue).joined(separator: ",")):\($0.springCareCompletedSteps.map(\.rawValue).joined(separator: ",")):\($0.lastFertilizerBagReplacedAt?.timeIntervalSince1970 ?? -1)"
            }
            .sorted()
            .joined(separator: "|")
        let garden = userProfile.defaultGarden
        let climateKey = "\(garden?.hemisphere?.rawValue ?? "-")|\(garden?.season?.rawValue ?? "-")"
        let locationsKey = referenceDataService.locations
            .map {
                "\($0.id.uuidString):\($0.environment.setting?.rawValue ?? ""):\($0.greenhouseSpringCheckYear.map(String.init) ?? "nil")"
            }
            .sorted()
            .joined(separator: "|")
        let weatherKey = weatherService.snapshot.map { String($0.fetchedAt.timeIntervalSince1970) } ?? "nil"
        // Do not include taskService.revision — sync writes Tasks and would loop forever.
        return "\(treesKey)|\(climateKey)|\(locationsKey)|\(referenceDataManager.revision)|\(weatherKey)|\(appSettings.winterCareReminderMonth)|\(appSettings.winterCareReminderDay)|\(appSettings.winterCareFrostCelsius)|\(appSettings.springCareReminderMonth)|\(appSettings.springCareReminderDay)|\(appSettings.greenhouseSpringReminderMonth)|\(appSettings.greenhouseSpringReminderDay)|\(appSettings.fertilizerBagsIntervalWeeks)|\(appSettings.careAutomationEpoch)"
    }

    var body: some Scene {
        WindowGroup {
            // GeometryReader breaks Dashboard/sidebar intrinsic height (~1700pt)
            // from driving the NSWindow size (AX shrink to 700 was blown back to 1699).
            GeometryReader { proxy in
                Group {
                    if libraryService.isLibraryReady {
                        ContentView()
                    } else {
                        FirstLaunchWizardView()
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .frame(minWidth: 960, minHeight: 560)
            // Must not intercept clicks — full-bleed NSView steals traffic lights.
            .background(MainWindowMinSizeBridge().allowsHitTesting(false))
            .id(appSettings.theme)
            .saveWhenLibraryCloses {
                appSettings.persistLibrarySettingsToPackage()
            }
            .bonsaiWorldChrome()
            .environment(appState)
            .environment(appSettings)
            .environment(treeListColumnConfiguration)
            .environment(userProfile)
            .environment(previewData)
            .environment(referenceDataService)
            .environment(referenceDataManager)
            .environment(botanicalService)
            .environment(storageService)
            .environment(libraryCloudSyncEngine)
            .environment(libraryService)
            .environment(imageService)
            .environment(galleryService)
            .environment(imageImportService)
            .environment(treeService)
            .environment(potService)
            .environment(displayTableService)
            .environment(greenhouseService)
            .environment(yamadoriService)
            .environment(treeProjectService)
            .environment(seedStratificationCatalog)
            .environment(seedBatchService)
            .environment(nurseryPropagationService)
            .environment(mediaLibraryService)
            .environment(knowledgeResourceService)
            .environment(simpleCatalogService)
            .environment(economyLedgerService)
            .environment(soilStockService)
            .environment(inventoryStockService)
            .environment(measurementHistory)
            .environment(workService)
            .environment(journalService)
            .environment(taskService)
            .environment(winterCareService)
            .environment(springCareService)
            .environment(greenhouseCareService)
            .environment(fertilizerBagsService)
            .environment(repottingCareService)
            .environment(seasonalPrepService)
            .environment(growingIntelligence)
            .environment(weatherService)
            .environment(telldusService)
            .environment(rainPointService)
            .environment(careNotificationService)
            .task(id: taskService.revision) {
                careNotificationService.refresh()
            }
            .task(id: weatherService.snapshot?.fetchedAt.timeIntervalSince1970 ?? -1) {
                let garden = userProfile.defaultGarden
                let hasPosition = garden?.latitude != nil && garden?.longitude != nil
                let risks: [String]
                if let snapshot = weatherService.snapshot {
                    risks = WeatherRiskAssessment.todaysRisks(for: snapshot)
                } else {
                    risks = []
                }
                MacWeatherAlertsNotifier.sync(risks: risks, hasGardenPosition: hasPosition)
            }
            .task(id: seasonalCareSyncToken) {
                try? winterCareService.syncWinterCareTask(snapshot: weatherService.snapshot)
                try? springCareService.syncSpringCareTask()
                try? greenhouseCareService.syncGreenhouseSpringCheckTask()
                try? fertilizerBagsService.syncFertilizerBagsTask()
                try? speciesCareService.sync(
                    hemisphere: userProfile.defaultGarden?.hemisphere,
                    season: userProfile.defaultGarden?.season
                )
                try? seasonalPrepService.sync(
                    hemisphere: userProfile.defaultGarden?.hemisphere,
                    season: userProfile.defaultGarden?.season
                )
                for tree in treeService.trees {
                    try? repottingCareService.syncSchedule(for: tree.id)
                }
                _ = seedBatchService.healMissingStratificationChecks()
            }
            .task {
                // Cold launch with an already-open library never fires isLibraryReady onChange.
                // Only attach profile storage — full session attach is for library switches / ZIP restore.
                if libraryService.isLibraryReady {
                    userProfile.attachLibraryProfileStorage(storageService)
                    treeProjectService.prepareDiskCatalogIfNeeded()
                    treeProjectService.reload()
                }
                attachTreeDeleteUndo()
            }
            .onChange(of: libraryService.isLibraryReady) { wasReady, isReady in
                guard isReady, !wasReady else { return }
                Task { @MainActor in
                    attachActiveLibrarySession()
                }
            }
            .onChange(of: libraryService.librarySessionRevision) { _, _ in
                guard libraryService.isLibraryReady else { return }
                Task { @MainActor in
                    attachActiveLibrarySession()
                }
            }
            .task(id: libraryService.isLibraryReady) {
                guard libraryService.isLibraryReady else { return }
                libraryService.requestImageFoldersDownloadOnce()
                libraryService.startExternalLibraryRefresh {
                    reloadSharedLibraryPhotos()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    libraryService.refreshExternalLibraryIfChanged()
                    Task { await libraryCloudSyncEngine.fetchNow() }
                } else if phase == .inactive || phase == .background {
                    appSettings.persistLibrarySettingsToPackage()
                }
            }
            .onChange(of: treeService.trees.count) { _, count in
                if count > 0, treeService.pendingCatalogAdoption == nil {
                    appState.emptyTreesLibraryAcknowledged = false
                    isEmptyTreesChoicePresented = false
                } else {
                    presentEmptyTreesChoiceIfNeeded()
                }
            }
            .onChange(of: treeService.pendingCatalogAdoption?.reason) { _, _ in
                presentEmptyTreesChoiceIfNeeded()
            }
            .onChange(of: libraryService.librarySessionRevision) { _, _ in
                // Empty Personal bumps revision while intentionally empty — keep acknowledgment.
                if appState.emptyTreesLibraryAcknowledged, treeService.trees.isEmpty {
                    isEmptyTreesChoicePresented = false
                    return
                }
                if treeService.trees.count > 0 {
                    appState.emptyTreesLibraryAcknowledged = false
                }
                presentEmptyTreesChoiceIfNeeded()
            }
            .onChange(of: appState.emptyTreesLibraryAcknowledged) { _, acknowledged in
                if acknowledged {
                    isEmptyTreesChoicePresented = false
                }
            }
            .task(id: libraryService.isLibraryReady) {
                presentEmptyTreesChoiceIfNeeded()
                presentLibraryBackupReminderIfNeeded()
            }
            .onChange(of: isEmptyTreesChoicePresented) { _, isPresented in
                if !isPresented {
                    presentLibraryBackupReminderIfNeeded()
                }
            }
            .sheet(isPresented: $isEmptyTreesChoicePresented) {
                EmptyTreesLibraryChoiceView {
                    appState.acknowledgeEmptyTreesLibrary()
                    isEmptyTreesChoicePresented = false
                }
                .environment(libraryService)
                .environment(storageService)
                .environment(treeService)
                .environment(userProfile)
                .environment(appState)
            }
            .sheet(isPresented: $isLibraryBackupReminderPresented) {
                LibraryBackupReminderSheet(
                    onSaveBackup: {
                        let outcome = await LibraryZipBackupWorkflow.saveBackupZIP(
                            storage: storageService,
                            userProfile: userProfile,
                            referenceDataManager: referenceDataManager,
                            botanicalService: botanicalService,
                            appSettings: appSettings
                        )
                        switch outcome {
                        case .saved(let destination):
                            ExportFileDelivery.stripQuarantine(from: destination)
                            NSWorkspace.shared.open(destination)
                            isLibraryBackupReminderPresented = false
                        case .cancelled:
                            break
                        case .failed:
                            // Keep the modal open so the grower can try again or choose another action.
                            break
                        }
                    },
                    onNotThisTime: {
                        appSettings.noteLibraryBackupSkippedThisTime()
                        isLibraryBackupReminderPresented = false
                    },
                    onPostpone: {
                        appSettings.noteLibraryBackupPostponed()
                        isLibraryBackupReminderPresented = false
                    },
                    onOpenSettings: {
                        isLibraryBackupReminderPresented = false
                        appState.openLibraryManagement()
                    }
                )
            }
        }
        // Automatic — contentMinSize was locking height to Dashboard scroll
        // content (window taller than display; could not shrink / drag down).
        // Floor comes from MainWindowMinSizeBridge → NSWindow.minSize.
        .windowResizability(.automatic)
        .defaultSize(width: 1280, height: 840)

        WindowGroup(id: TreeImageViewerContext.windowID, for: TreeImageViewerContext.self) { $context in
            if let context {
                TreeImageViewerView(context: context)
                    .environment(imageService)
                    .environment(treeService)
            }
        }
        .defaultSize(width: 960, height: 720)

        // Tree Workspace — full Bonsai World window per Tree (Blueprint §5.2.2–§5.2.4).
        // Shared Library / TreeService; independent AppState lives inside TreeWorkspaceWindowView.
        WindowGroup(id: TreeWorkspaceWindowContext.windowID, for: TreeWorkspaceWindowContext.self) { $context in
            if let context {
                TreeWorkspaceWindowView(treeID: context.treeID)
                    .id(appSettings.theme)
                    .environment(appSettings)
                    .environment(treeListColumnConfiguration)
                    .environment(userProfile)
                    .environment(previewData)
                    .environment(referenceDataService)
                    .environment(referenceDataManager)
                    .environment(botanicalService)
                    .environment(storageService)
                    .environment(libraryService)
                    .environment(imageService)
                    .environment(galleryService)
                    .environment(imageImportService)
                    .environment(treeService)
                    .environment(potService)
                    .environment(displayTableService)
                    .environment(greenhouseService)
                    .environment(yamadoriService)
            .environment(treeProjectService)
                    .environment(seedStratificationCatalog)
                    .environment(seedBatchService)
                    .environment(nurseryPropagationService)
                    .environment(mediaLibraryService)
                    .environment(knowledgeResourceService)
                    .environment(simpleCatalogService)
                    .environment(economyLedgerService)
                    .environment(soilStockService)
                    .environment(inventoryStockService)
                    .environment(measurementHistory)
                    .environment(workService)
                    .environment(journalService)
                    .environment(taskService)
                    .environment(winterCareService)
                    .environment(fertilizerBagsService)
                    .environment(springCareService)
                    .environment(greenhouseCareService)
            .environment(repottingCareService)
                    .environment(growingIntelligence)
                    .environment(weatherService)
            }
        }
        .defaultSize(width: 1100, height: 760)

        // Yamadori trip workspace — full Bonsai World window per trip.
        WindowGroup(id: YamadoriTripWorkspaceWindowContext.windowID, for: YamadoriTripWorkspaceWindowContext.self) { $context in
            if let context {
                YamadoriTripWorkspaceWindowView(tripID: context.tripID)
                    .environment(appSettings)
                    .environment(treeListColumnConfiguration)
                    .environment(userProfile)
                    .environment(previewData)
                    .environment(referenceDataService)
                    .environment(referenceDataManager)
                    .environment(botanicalService)
                    .environment(storageService)
                    .environment(libraryService)
                    .environment(imageService)
                    .environment(galleryService)
                    .environment(imageImportService)
                    .environment(treeService)
                    .environment(potService)
                    .environment(displayTableService)
                    .environment(greenhouseService)
                    .environment(yamadoriService)
            .environment(treeProjectService)
                    .environment(seedStratificationCatalog)
                    .environment(seedBatchService)
                    .environment(nurseryPropagationService)
                    .environment(mediaLibraryService)
                    .environment(knowledgeResourceService)
                    .environment(simpleCatalogService)
                    .environment(economyLedgerService)
                    .environment(soilStockService)
                    .environment(inventoryStockService)
                    .environment(measurementHistory)
                    .environment(workService)
                    .environment(journalService)
                    .environment(taskService)
                    .environment(winterCareService)
                    .environment(fertilizerBagsService)
                    .environment(springCareService)
                    .environment(greenhouseCareService)
            .environment(repottingCareService)
                    .environment(growingIntelligence)
                    .environment(weatherService)
            }
        }
        .defaultSize(width: 1100, height: 760)

        // Cuttings / Air Layers / Grafting — dedicated window per project (double-click).
        WindowGroup(id: NurseryPropagationWorkspaceWindowContext.windowID, for: NurseryPropagationWorkspaceWindowContext.self) { $context in
            if let context {
                NurseryPropagationWorkspaceWindowView(kind: context.kind, projectID: context.projectID)
                    .id(appSettings.theme)
                    .environment(appSettings)
                    .environment(treeListColumnConfiguration)
                    .environment(userProfile)
                    .environment(previewData)
                    .environment(referenceDataService)
                    .environment(referenceDataManager)
                    .environment(botanicalService)
                    .environment(storageService)
                    .environment(libraryService)
                    .environment(imageService)
                    .environment(galleryService)
                    .environment(imageImportService)
                    .environment(treeService)
                    .environment(potService)
                    .environment(displayTableService)
                    .environment(greenhouseService)
                    .environment(yamadoriService)
            .environment(treeProjectService)
                    .environment(seedStratificationCatalog)
                    .environment(seedBatchService)
                    .environment(nurseryPropagationService)
                    .environment(mediaLibraryService)
                    .environment(knowledgeResourceService)
                    .environment(simpleCatalogService)
                    .environment(economyLedgerService)
                    .environment(soilStockService)
                    .environment(inventoryStockService)
                    .environment(measurementHistory)
                    .environment(workService)
                    .environment(journalService)
                    .environment(taskService)
                    .environment(winterCareService)
                    .environment(fertilizerBagsService)
                    .environment(springCareService)
                    .environment(greenhouseCareService)
            .environment(repottingCareService)
                    .environment(growingIntelligence)
                    .environment(weatherService)
            }
        }
        .defaultSize(width: 900, height: 700)

        // Seed Batch workspace — dedicated window per batch (double-click from list).
        WindowGroup(id: SeedBatchWorkspaceWindowContext.windowID, for: SeedBatchWorkspaceWindowContext.self) { $context in
            if let context {
                SeedBatchWorkspaceWindowView(batchID: context.batchID)
                    .id(appSettings.theme)
                    .environment(appSettings)
                    .environment(treeListColumnConfiguration)
                    .environment(userProfile)
                    .environment(previewData)
                    .environment(referenceDataService)
                    .environment(referenceDataManager)
                    .environment(botanicalService)
                    .environment(storageService)
                    .environment(libraryService)
                    .environment(imageService)
                    .environment(galleryService)
                    .environment(imageImportService)
                    .environment(treeService)
                    .environment(potService)
                    .environment(displayTableService)
                    .environment(greenhouseService)
                    .environment(yamadoriService)
            .environment(treeProjectService)
                    .environment(seedStratificationCatalog)
                    .environment(seedBatchService)
                    .environment(nurseryPropagationService)
                    .environment(mediaLibraryService)
                    .environment(knowledgeResourceService)
                    .environment(simpleCatalogService)
                    .environment(economyLedgerService)
                    .environment(soilStockService)
                    .environment(inventoryStockService)
                    .environment(measurementHistory)
                    .environment(workService)
                    .environment(journalService)
                    .environment(taskService)
                    .environment(winterCareService)
                    .environment(fertilizerBagsService)
                    .environment(springCareService)
                    .environment(greenhouseCareService)
            .environment(repottingCareService)
                    .environment(growingIntelligence)
                    .environment(weatherService)
            }
        }
        .defaultSize(width: 900, height: 700)

        // Yamadori Find workspace — full Bonsai World window per Find.
        WindowGroup(id: YamadoriFindWorkspaceWindowContext.windowID, for: YamadoriFindWorkspaceWindowContext.self) { $context in
            if let context {
                YamadoriFindWorkspaceWindowView(findID: context.findID, tripID: context.tripID)
                    .environment(appSettings)
                    .environment(treeListColumnConfiguration)
                    .environment(userProfile)
                    .environment(previewData)
                    .environment(referenceDataService)
                    .environment(referenceDataManager)
                    .environment(botanicalService)
                    .environment(storageService)
                    .environment(libraryService)
                    .environment(imageService)
                    .environment(galleryService)
                    .environment(imageImportService)
                    .environment(treeService)
                    .environment(potService)
                    .environment(displayTableService)
                    .environment(greenhouseService)
                    .environment(yamadoriService)
            .environment(treeProjectService)
                    .environment(seedStratificationCatalog)
                    .environment(seedBatchService)
                    .environment(nurseryPropagationService)
                    .environment(mediaLibraryService)
                    .environment(knowledgeResourceService)
                    .environment(simpleCatalogService)
                    .environment(economyLedgerService)
                    .environment(soilStockService)
                    .environment(inventoryStockService)
                    .environment(measurementHistory)
                    .environment(workService)
                    .environment(journalService)
                    .environment(taskService)
                    .environment(winterCareService)
                    .environment(fertilizerBagsService)
                    .environment(springCareService)
                    .environment(greenhouseCareService)
            .environment(repottingCareService)
                    .environment(growingIntelligence)
                    .environment(weatherService)
            }
        }
        .defaultSize(width: 1100, height: 760)

        // Image Workspace — full Bonsai World window per image (Blueprint §5.5).
        WindowGroup(id: ImageWorkspaceWindowContext.windowID, for: ImageWorkspaceWindowContext.self) { $context in
            if let context {
                ImageWorkspaceWindowView(imageID: context.imageID)
                    .environment(appSettings)
                    .environment(treeListColumnConfiguration)
                    .environment(userProfile)
                    .environment(previewData)
                    .environment(referenceDataService)
                    .environment(referenceDataManager)
                    .environment(botanicalService)
                    .environment(storageService)
                    .environment(libraryService)
                    .environment(imageService)
                    .environment(galleryService)
                    .environment(imageImportService)
                    .environment(treeService)
                    .environment(potService)
                    .environment(displayTableService)
                    .environment(greenhouseService)
                    .environment(yamadoriService)
            .environment(treeProjectService)
                    .environment(seedStratificationCatalog)
                    .environment(seedBatchService)
                    .environment(nurseryPropagationService)
                    .environment(mediaLibraryService)
                    .environment(knowledgeResourceService)
                    .environment(simpleCatalogService)
                    .environment(economyLedgerService)
                    .environment(soilStockService)
                    .environment(inventoryStockService)
                    .environment(measurementHistory)
                    .environment(workService)
                    .environment(journalService)
                    .environment(taskService)
                    .environment(winterCareService)
                    .environment(fertilizerBagsService)
                    .environment(springCareService)
                    .environment(greenhouseCareService)
            .environment(repottingCareService)
                    .environment(growingIntelligence)
                    .environment(weatherService)
            }
        }
        .defaultSize(width: 1100, height: 760)

        // Crop Workspace — focused non-destructive crop for one Original (Blueprint §5.5).
        WindowGroup(id: CropWorkspaceWindowContext.windowID, for: CropWorkspaceWindowContext.self) { $context in
            if let context {
                CropWorkspaceView(imageID: context.imageID)
                    .environment(imageService)
                    .environment(appSettings)
                    .bonsaiWorldChrome()
            }
        }
        .defaultSize(width: 1180, height: 780)
    }

    @MainActor
    private func presentEmptyTreesChoiceIfNeeded() {
        guard libraryService.isLibraryReady else { return }
        if treeService.pendingCatalogAdoption != nil {
            isEmptyTreesChoicePresented = true
            return
        }
        guard treeService.trees.isEmpty else { return }
        guard !appState.emptyTreesLibraryAcknowledged else { return }
        isEmptyTreesChoicePresented = true
    }

    @MainActor
    private func presentLibraryBackupReminderIfNeeded() {
        guard libraryService.isLibraryReady else { return }
        guard !isEmptyTreesChoicePresented else { return }
        guard !didOfferLibraryBackupReminderThisSession else { return }
        guard appSettings.isLibraryBackupReminderDue else { return }
        didOfferLibraryBackupReminderThisSession = true
        isLibraryBackupReminderPresented = true
    }

    @MainActor
    private func reloadSharedLibraryPhotos() {
        treeService.reload()
        imageService.attachStorage(storageService)
        photoIndexStore.rebuildFromTreesAsSourceOfTruth(treeService.trees)
    }

    @MainActor
    private func attachActiveLibrarySession() {
        bonsaiNameSequenceStore.setLibraryPersistenceEnabled(true)
        let service = Self.makeTreeService(
            previewData: previewData,
            storage: storageService,
            libraryReady: true,
            photoIndex: photoIndexStore,
            bonsaiNameSequences: bonsaiNameSequenceStore
        )
        service.repairBotanicalIdentity(
            genera: referencePreviewData.genus,
            species: referencePreviewData.species,
            cultivars: referencePreviewData.cultivars
        )
        treeService = service
        service.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(treeService: service)
        userProfile.cloudSyncApplier = macLibraryCloudSyncApplier
        referenceDataManager.cloudSyncApplier = macLibraryCloudSyncApplier
        let potRepository = Self.makePotRepository(storage: storageService, libraryReady: true)
        potService = PotService(repository: potRepository, treeService: service)
        potService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(potService: potService)
        taskService.attachPotService(potService)
        let displayTableRepository = Self.makeDisplayTableRepository(storage: storageService, libraryReady: true)
        displayTableService = DisplayTableService(repository: displayTableRepository, treeService: service)
        let greenhouseRepository = Self.makeGreenhouseRepository(storage: storageService, libraryReady: true)
        greenhouseService = GreenhouseService(
            repository: greenhouseRepository,
            referenceDataManager: referenceDataManager,
            treeService: service
        )
        _ = greenhouseService.restoreGreenhousesFromLocationsForManualCleanupIfNeeded()
        let yamadoriRepository = Self.makeYamadoriRepository(storage: storageService, libraryReady: true)
        yamadoriService = YamadoriService(repository: yamadoriRepository, treeService: service)
        yamadoriService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(yamadoriService: yamadoriService)
        let treeProjectRepository = Self.makeTreeProjectRepository(storage: storageService, libraryReady: true)
        treeProjectService = TreeProjectService(
            repository: treeProjectRepository,
            treeService: service,
            referenceData: referenceDataService
        )
        treeProjectService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(treeProjectService: treeProjectService)
        treeProjectService.prepareDiskCatalogIfNeeded()
        treeProjectService.reload()
        imageService.attachStorage(storageService)
        growingIntelligence = GrowingIntelligenceService(
            treeService: service,
            referenceData: referenceDataService,
            profile: userProfile
        )

        let gardenRepository = Self.makeGardenRepository(
            storage: storageService,
            libraryReady: true
        )
        userProfile.attachLibraryGardenRepository(gardenRepository)
        userProfile.attachLibraryProfileStorage(storageService)

        let locationRepository = Self.makeLocationRepository(
            storage: storageService,
            libraryReady: true,
            referencePreviewData: referencePreviewData
        )
        referenceDataManager.attachLibraryLocationRepository(locationRepository)

        let potBrandRepository = Self.makePotBrandRepository(
            storage: storageService,
            libraryReady: true,
            referencePreviewData: referencePreviewData
        )
        referenceDataManager.attachLibraryPotBrandRepository(potBrandRepository)

        let soilMixRepository = LibrarySoilMixRepository(storage: storageService)
        referenceDataManager.attachLibrarySoilMixRepository(soilMixRepository)
        referenceDataManager.attachLibraryReferenceCatalogRepository(
            LibraryReferenceCatalogRepository(storage: storageService)
        )
        _ = TreeStageMigrationService.migrateDevelopmentStagesIfNeeded(
            treeService: treeService,
            referencePreviewData: referencePreviewData,
            persistCatalog: {
                referenceDataManager.flushReferenceCatalogToOpenLibrary()
            }
        )
        botanicalService.attachLibraryBotanicalCatalogRepository(
            LibraryBotanicalCatalogRepository(storage: storageService)
        )

        let workRepository = Self.makeWorkRepository(
            storage: storageService,
            libraryReady: true
        )
        workService.attachLibraryWorkRepository(workRepository)
        workService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(workService: workService)

        let journalRepository = Self.makeJournalRepository(
            storage: storageService,
            libraryReady: true
        )
        journalService.attachLibraryJournalRepository(journalRepository)
        journalService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(journalService: journalService)

        let taskRepository = Self.makeTaskRepository(
            storage: storageService,
            libraryReady: true
        )
        taskService.attachLibraryTaskRepository(taskRepository)
        taskService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(taskService: taskService)

        let scheduleRepository = Self.makeScheduleRepository(
            storage: storageService,
            libraryReady: true
        )
        taskService.attachLibraryScheduleRepository(scheduleRepository)

        seedBatchService = SeedBatchService(
            repository: Self.makeSeedBatchRepository(storage: storageService, libraryReady: true),
            catalog: seedStratificationCatalog,
            treeService: service,
            taskService: taskService,
            referenceData: referenceDataService
        )
        seedBatchService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(seedBatchService: seedBatchService)
        _ = seedBatchService.healMissingStratificationChecks()
        careNotificationService.refresh()
        nurseryPropagationService = NurseryPropagationService(
            repository: Self.makeNurseryPropagationRepository(storage: storageService, libraryReady: true),
            treeService: service,
            referenceData: referenceDataService,
            taskService: taskService
        )
        nurseryPropagationService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(nurseryPropagationService: nurseryPropagationService)
        mediaLibraryService.attachRepository(
            Self.makeMediaLibraryRepository(storage: storageService, libraryReady: true)
        )
        knowledgeResourceService.attachRepository(
            Self.makeKnowledgeResourceRepository(storage: storageService, libraryReady: true)
        )
        simpleCatalogService.attachRepository(
            Self.makeSimpleCatalogRepository(storage: storageService, libraryReady: true)
        )
        economyLedgerService.attachRepository(
            Self.makeEconomyLedgerRepository(storage: storageService, libraryReady: true)
        )
        soilStockService = SoilStockService(
            repository: Self.makeSoilStockRepository(storage: storageService, libraryReady: true),
            taskService: taskService,
            referenceData: referenceDataService
        )
        soilStockService.cloudSyncApplier = macLibraryCloudSyncApplier
        macLibraryCloudSyncApplier.attach(soilStockService: soilStockService)
        inventoryStockService = InventoryStockService(
            repository: Self.makeInventoryStockRepository(storage: storageService, libraryReady: true)
        )
        galleryService = GalleryService(
            imageService: imageService,
            treeService: service,
            yamadoriService: yamadoriService,
            potService: potService,
            soilStockService: soilStockService,
            inventoryStockService: inventoryStockService,
            userProfile: userProfile
        )

        photoIndexStore.reload()
        measurementHistory.reload()
        bonsaiNameSequenceStore.reload()
        service.reconcileMeasurementDimensions(using: measurementHistory)
        attachTreeDeleteUndo()
    }

    @MainActor
    private func attachTreeDeleteUndo() {
        appState.treeDeleteUndoTarget.attach(
            treeService: treeService,
            potService: potService,
            taskService: taskService,
            yamadoriService: yamadoriService,
            measurementHistory: measurementHistory,
            appState: appState
        )
        appState.libraryUndo.attach(
            treeService: treeService,
            yamadoriService: yamadoriService,
            imageService: imageService,
            potService: potService,
            taskService: taskService,
            workService: workService,
            referenceDataManager: referenceDataManager
        )
    }

    // MARK: - Repository bootstrap

    /// P1: stamp the open library so Drive-package builds can go read-only later.
    private static func markP1CloudSyncActiveIfNeeded(storage: StorageService) {
        let path = LibraryPackageLayout.libraryMigrationMarkerFileName
        var marker = LibraryMigrationMarker.makeP0(
            treeCount: 0,
            source: storage.libraryPackagePathDisplay
        )
        if let data = try? storage.loadPackageFile(relativePath: path),
           let existing = try? JSONDecoder().decode(LibraryMigrationMarker.self, from: data) {
            marker = existing
        }
        marker.phase = LibraryMigrationMarker.phaseP2DriveRetired
        marker.note = "P2: local package is working disk; CloudKit syncs records; iCloud Drive package is not live. Delete Drive copy in Finder after ZIP if desired."
        marker.writtenAt = ISO8601DateFormatter().string(from: Date())
        if let encoded = try? JSONEncoder().encode(marker) {
            try? storage.savePackageFile(
                relativePath: path,
                data: encoded,
                allowEmptyOverwrite: true
            )
        }
    }

    /// Preview catalog only before a library exists; library-backed once a library is ready.
    private static func makeTreeService(
        previewData: PreviewData,
        storage: StorageService,
        libraryReady: Bool,
        photoIndex: TreePhotoIndexStore,
        bonsaiNameSequences: BonsaiNameSequenceStore
    ) -> TreeService {
        let repository = makeTreeRepository(
            storage: storage,
            libraryReady: libraryReady,
            previewData: previewData,
            bonsaiNameSequences: bonsaiNameSequences
        )
        let collectionRepository = makeCollectionRepository(
            storage: storage,
            libraryReady: libraryReady,
            previewData: previewData
        )
        return TreeService(
            repository: repository,
            collectionRepository: collectionRepository,
            photoIndex: photoIndex,
            bonsaiNameSequences: bonsaiNameSequences
        )
    }

    private static func makeTreeRepository(
        storage: StorageService,
        libraryReady: Bool,
        previewData: PreviewData,
        bonsaiNameSequences: BonsaiNameSequenceStore
    ) -> any TreeRepository {
        guard libraryReady else {
            return PreviewTreeRepository(previewData: previewData)
        }

        let libraryRepository = LibraryTreeRepository(storage: storage)
        _ = TreeMigrationService.migrateIfNeeded(
            storage: storage,
            libraryReady: true,
            libraryRepository: libraryRepository,
            bonsaiNameSequences: bonsaiNameSequences
        )
        return libraryRepository
    }

    private static func makeCollectionRepository(
        storage: StorageService,
        libraryReady: Bool,
        previewData: PreviewData
    ) -> any CollectionRepository {
        guard libraryReady else {
            return PreviewCollectionRepository(previewData: previewData)
        }

        let libraryRepository = LibraryCollectionRepository(storage: storage)
        _ = CollectionMigrationService.migrateIfNeeded(
            storage: storage,
            libraryReady: true,
            libraryRepository: libraryRepository
        )
        return libraryRepository
    }

    /// Preview/UserDefaults-backed only before a library exists; library-backed once ready.
    private static func makeGardenRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any GardenRepository {
        let userDefaultsRepository = UserDefaultsGardenRepository()
        guard libraryReady else {
            return userDefaultsRepository
        }

        let libraryRepository = LibraryGardenRepository(storage: storage)
        _ = GardenMigrationService.migrateIfNeeded(
            storage: storage,
            libraryReady: true,
            sourceRepository: userDefaultsRepository,
            libraryRepository: libraryRepository
        )
        return libraryRepository
    }

    /// Preview catalog only before a library exists; library-backed once ready.
    /// Syncs `referencePreviewData.locations` from disk so `ReferenceDataService`'s
    /// direct in-memory reads reflect the persisted (possibly just-migrated) catalog.
    private static func makeLocationRepository(
        storage: StorageService,
        libraryReady: Bool,
        referencePreviewData: ReferencePreviewData
    ) -> any LocationRepository {
        let previewRepository = PreviewLocationRepository(store: referencePreviewData)
        guard libraryReady else {
            return previewRepository
        }

        let libraryRepository = LibraryLocationRepository(storage: storage)
        _ = LocationMigrationService.migrateIfNeeded(
            storage: storage,
            libraryReady: true,
            previewRepository: previewRepository,
            libraryRepository: libraryRepository
        )
        referencePreviewData.locations = libraryRepository.getAllLocations()
        return libraryRepository
    }

    /// In-memory only before a library exists (no legacy data to migrate); library-backed
    /// once ready. Same shape as Garden/Location, minus a migration step.
    private static func makeWorkRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any WorkRepository {
        guard libraryReady else {
            return PreviewWorkRepository()
        }
        return LibraryWorkRepository(storage: storage)
    }

    private static func makeJournalRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any JournalRepository {
        guard libraryReady else {
            return PreviewJournalRepository()
        }
        return LibraryJournalRepository(storage: storage)
    }

    /// In-memory only before a library exists (no legacy data to migrate); library-backed
    /// once ready. Same shape as Work — Pot is a brand-new entity with no legacy data.
    private static func makePotRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any PotRepository {
        guard libraryReady else {
            return PreviewPotRepository()
        }
        return LibraryPotRepository(storage: storage)
    }

    private static func makeDisplayTableRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any DisplayTableRepository {
        guard libraryReady else {
            return PreviewDisplayTableRepository()
        }
        return LibraryDisplayTableRepository(storage: storage)
    }

    private static func makeGreenhouseRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any GreenhouseRepository {
        guard libraryReady else {
            return PreviewGreenhouseRepository()
        }
        return LibraryGreenhouseRepository(storage: storage)
    }

    private static func makeYamadoriRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any YamadoriRepository {
        guard libraryReady else {
            return PreviewYamadoriRepository()
        }
        return LibraryYamadoriRepository(storage: storage)
    }

    private static func makeTreeProjectRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any TreeProjectRepository {
        guard libraryReady else {
            return PreviewTreeProjectRepository()
        }
        return LibraryTreeProjectRepository(storage: storage)
    }

    private static func makeSeedBatchRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any SeedBatchRepository {
        guard libraryReady else {
            return PreviewSeedBatchRepository()
        }
        return LibrarySeedBatchRepository(storage: storage)
    }

    private static func makeNurseryPropagationRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any NurseryPropagationRepository {
        guard libraryReady else {
            return PreviewNurseryPropagationRepository()
        }
        return LibraryNurseryPropagationRepository(storage: storage)
    }

    private static func makeMediaLibraryRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any MediaLibraryRepository {
        guard libraryReady else {
            return PreviewMediaLibraryRepository()
        }
        return LibraryMediaLibraryRepository(storage: storage)
    }

    private static func makeKnowledgeResourceRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any KnowledgeResourceRepository {
        guard libraryReady else {
            return PreviewKnowledgeResourceRepository()
        }
        return LibraryKnowledgeResourceRepository(storage: storage)
    }

    private static func makeSimpleCatalogRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any SimpleCatalogRepository {
        guard libraryReady else {
            return PreviewSimpleCatalogRepository()
        }
        return LibrarySimpleCatalogRepository(storage: storage)
    }

    private static func makeEconomyLedgerRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any EconomyLedgerRepository {
        guard libraryReady else {
            return PreviewEconomyLedgerRepository()
        }
        return LibraryEconomyLedgerRepository(storage: storage)
    }

    private static func makeSoilStockRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any SoilStockRepository {
        guard libraryReady else {
            return PreviewSoilStockRepository()
        }
        return LibrarySoilStockRepository(storage: storage)
    }

    private static func makeInventoryStockRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any InventoryStockRepository {
        guard libraryReady else {
            return PreviewInventoryStockRepository()
        }
        return LibraryInventoryStockRepository(storage: storage)
    }

    /// Preview catalog only before a library exists; library-backed once ready.
    /// Seeds curated Brand/Maker reference data on first library attach when the
    /// catalog file is absent. Never overwrites an existing user catalog.
    private static func makePotBrandRepository(
        storage: StorageService,
        libraryReady: Bool,
        referencePreviewData: ReferencePreviewData
    ) -> any PotBrandRepository {
        let previewRepository = PreviewPotBrandRepository(store: referencePreviewData)
        guard libraryReady else {
            return previewRepository
        }

        let libraryRepository = LibraryPotBrandRepository(storage: storage)
        _ = PotBrandMigrationService.migrateIfNeeded(
            storage: storage,
            libraryReady: true,
            previewRepository: previewRepository,
            libraryRepository: libraryRepository
        )
        referencePreviewData.potBrands = libraryRepository.getAllBrands()
        referencePreviewData.potMakers = libraryRepository.getAllMakers()
        return libraryRepository
    }

    /// In-memory only before a library exists (no legacy data to migrate); library-backed
    /// once ready. Same shape as Work.
    private static func makeTaskRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any TaskRepository {
        guard libraryReady else {
            return PreviewTaskRepository()
        }
        return LibraryTaskRepository(storage: storage)
    }

    /// In-memory only before a library exists (no legacy data to migrate); library-backed
    /// once ready. Same shape as Task/Work.
    private static func makeScheduleRepository(
        storage: StorageService,
        libraryReady: Bool
    ) -> any ScheduleRepository {
        guard libraryReady else {
            return PreviewScheduleRepository()
        }
        return LibraryScheduleRepository(storage: storage)
    }
}

/// Quit Apple Event (you, or a relaunch that asks the app to quit) flushes open edits first.
final class BonsaiHubQuitDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MainActor.assumeIsolated {
            LibraryCloseSave.flush()
        }
        return .terminateNow
    }
}
