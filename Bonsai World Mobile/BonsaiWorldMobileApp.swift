//
//  BonsaiWorldMobileApp.swift
//  Bonsai World
//
//  iPhone + iPad entry. Local or iCloud library via DemoLibrary → MobileLibraryStore.
//  No CloudKit merge; ZIP remains the safety net.
//

import SwiftUI
import UIKit

private struct MobileBackupShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

@main
struct BonsaiWorldMobileApp: App {
    init() {
        // One page-title size on every screen. List pages were large; detail pages were inline.
        let headline = UIFont.preferredFont(forTextStyle: .headline)
        let title = UIFont.systemFont(ofSize: headline.pointSize, weight: .bold)
        let color = UIColor(red: 28 / 255, green: 27 / 255, blue: 25 / 255, alpha: 1)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: title,
            .foregroundColor: color
        ]
        let bar = UINavigationBar.appearance()
        bar.prefersLargeTitles = false
        let navigation = UINavigationBarAppearance()
        navigation.configureWithDefaultBackground()
        navigation.titleTextAttributes = attributes
        navigation.largeTitleTextAttributes = attributes
        let caption = UIFont.preferredFont(forTextStyle: .caption1)
        let button = UIBarButtonItemAppearance()
        let buttonAttributes: [NSAttributedString.Key: Any] = [.font: caption]
        button.normal.titleTextAttributes = buttonAttributes
        button.highlighted.titleTextAttributes = buttonAttributes
        navigation.buttonAppearance = button
        navigation.doneButtonAppearance = button
        navigation.backButtonAppearance = button
        bar.standardAppearance = navigation
        bar.scrollEdgeAppearance = navigation
        bar.compactAppearance = navigation

        let segmented = UISegmentedControl.appearance()
        let segmentAttributes: [NSAttributedString.Key: Any] = [.font: caption]
        segmented.setTitleTextAttributes(segmentAttributes, for: .normal)
        segmented.setTitleTextAttributes(segmentAttributes, for: .selected)
    }

    @Environment(\.scenePhase) private var scenePhase
    @State private var library: DemoLibrary?
    @State private var needsLibraryChoice = MobileLibraryStore.locationPreference == .undecided
    @State private var isBackupReminderPresented = false
    @State private var didOfferBackupReminderThisSession = false
    @State private var isLibraryManagementPresented = false
    @State private var backupShareItem: MobileBackupShareItem?

    var body: some Scene {
        WindowGroup {
            Group {
                if let library {
                    MobileRootView()
                        .environment(library)
                        .task {
                            // Ensure Appearance theme from UserDefaults is applied at launch.
                            _ = MobileRegionalPreferences.shared
                            // onChange(scenePhase) skips the initial .active — pull shared catalog now.
                            library.pullSharedLibraryFromCloud(forceReload: true)
                            presentBackupReminderIfNeeded(using: library)
                        }
                        .overlay {
                            if library.isOpeningICloudLibrary {
                                ZStack {
                                    BonsaiWorldColors.canvas
                                    VStack(spacing: FaloSpacing.medium) {
                                        ProgressView("Opening iCloud library")
                                        Text("Bonsai World can share one library with the Mac app through iCloud when you use the same Apple ID.")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                                            .multilineTextAlignment(.center)
                                            .padding(.horizontal, FaloSpacing.large)
                                        Button {
                                            MobileLibraryStore.locationPreference = .local
                                            NotificationCenter.default.post(
                                                name: .bonsaiMobileLibraryLocationDidChange,
                                                object: nil
                                            )
                                        } label: {
                                            Label("Keep library on this iPhone", systemImage: "iphone")
                                                .font(FaloTypography.caption)
                                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                                .frame(maxWidth: .infinity, minHeight: 44)
                                        }
                                        .padding(.horizontal, FaloSpacing.large)
                                    }
                                }
                                .ignoresSafeArea()
                                .task {
                                    await retryICloudLibraryIfStalled()
                                }
                            }
                        }
                        .sheet(isPresented: Binding(
                            get: { library.needsCatalogAdoptionChoice },
                            set: { if !$0 { library.declinePendingCatalogAdoption() } }
                        )) {
                            MobileCatalogAdoptionChoiceView()
                                .environment(library)
                        }
                        .sheet(isPresented: $isBackupReminderPresented) {
                            MobileLibraryBackupReminderSheet(
                                onSaveBackup: {
                                    do {
                                        let url = try library.prepareLibraryExportPackage()
                                        backupShareItem = MobileBackupShareItem(url: url)
                                        isBackupReminderPresented = false
                                    } catch {
                                        // Keep the modal open so the grower can retry or choose another action.
                                    }
                                },
                                onNotThisTime: {
                                    MobileLibraryBackupReminder.noteSkippedThisTime()
                                    isBackupReminderPresented = false
                                },
                                onPostpone: {
                                    MobileLibraryBackupReminder.notePostponed()
                                    isBackupReminderPresented = false
                                },
                                onOpenSettings: {
                                    isBackupReminderPresented = false
                                    isLibraryManagementPresented = true
                                }
                            )
                        }
                        .sheet(item: $backupShareItem) { item in
                            MobileShareSheet(items: [item.url]) {
                                backupShareItem = nil
                            }
                        }
                        .sheet(isPresented: $isLibraryManagementPresented) {
                            NavigationStack {
                                MobileLibraryManagementView()
                                    .environment(library)
                                    .toolbar {
                                        ToolbarItem(placement: .cancellationAction) {
                                            Button("Done") { isLibraryManagementPresented = false }
                                        }
                                    }
                            }
                        }
                        .onReceive(NotificationCenter.default.publisher(for: .bonsaiMobileLibraryLocationDidChange)) { _ in
                            Task { @MainActor in
                                let store = await MobileLibraryStore.resolvedPreferred()
                                self.library = DemoLibrary(store: store)
                            }
                        }
                        .onChange(of: scenePhase) { _, phase in
                            guard phase == .active else { return }
                            Task { @MainActor in
                                await attachICloudStoreIfNeeded()
                                // Always force a Trees.json pull when returning to the app on iCloud.
                                self.library?.pullSharedLibraryFromCloud(forceReload: true)
                                self.library?.retryMissingImages()
                                if let library = self.library {
                                    presentBackupReminderIfNeeded(using: library)
                                }
                            }
                        }
                } else if needsLibraryChoice {
                    MobileICloudLibraryPrompt { preference in
                        MobileLibraryStore.locationPreference = preference
                        needsLibraryChoice = false
                    }
                    .font(FaloTypography.caption)
                } else {
                    ProgressView()
                        .task {
                            let store = await MobileLibraryStore.resolvedPreferred()
                            library = DemoLibrary(store: store)
                        }
                }
            }
        }
    }

    @MainActor
    private func presentBackupReminderIfNeeded(using library: DemoLibrary) {
        guard !didOfferBackupReminderThisSession else { return }
        guard !library.needsCatalogAdoptionChoice else { return }
        guard !library.isOpeningICloudLibrary else { return }
        guard MobileLibraryBackupReminder.isDue else { return }
        didOfferBackupReminderThisSession = true
        isBackupReminderPresented = true
    }

    /// Keep CloudDocs registered and retry the real container until Trees.json is listed.
    /// Device never falls back to On This iPhone here — that left testers on a stale 94-tree local copy
    /// while Mac had already written Winter to iCloud.
    @MainActor
    private func retryICloudLibraryIfStalled() async {
        while library?.isOpeningICloudLibrary == true {
            #if targetEnvironment(simulator)
            let seconds: UInt64 = 2
            #else
            let seconds: UInt64 = 5
            #endif
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard library?.isOpeningICloudLibrary == true else { return }

            _ = await BonsaiWorldICloudLibrary.resolveLibraryRootURL(timeout: 30)

            if let iCloud = await MobileLibraryStore.iCloudDrive() {
                iCloud.requestFreshTreesDownload()
                let currentPath = library?.iCloudLibraryRootPath
                let newPath = iCloud.rootURL.standardizedFileURL.path
                if currentPath != newPath || iCloud.treesFileState() == .ready {
                    library = DemoLibrary(store: iCloud)
                    continue
                }
            }
            #if targetEnvironment(simulator)
            if library?.isOpeningICloudLibrary == true,
               await MobileLibraryStore.iCloudDrive() == nil {
                library = DemoLibrary(store: .applicationSupport())
                return
            }
            #endif
            library?.pullSharedLibraryFromCloud()
        }
    }

    @MainActor
    private func attachICloudStoreIfNeeded() async {
        guard MobileLibraryStore.locationPreference == .iCloud else { return }
        guard let iCloud = await MobileLibraryStore.iCloudDrive() else { return }
        if library?.isUsingICloudDrive == true,
           library?.iCloudLibraryRootPath == iCloud.rootURL.standardizedFileURL.path,
           library?.isOpeningICloudLibrary != true {
            return
        }
        if library?.isOpeningICloudLibrary == true, iCloud.treesFileState() != .ready,
           library?.iCloudLibraryRootPath == iCloud.rootURL.standardizedFileURL.path {
            iCloud.requestFreshTreesDownload()
            library?.pullSharedLibraryFromCloud()
            return
        }
        library = DemoLibrary(store: iCloud)
    }
}
