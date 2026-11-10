//
//  MobileLibraryManagementView.swift
//  Bonsai World
//
//  Settings → Library Management — location, export/import, clear, reset.
//  Backup / restore / empty align with Mac Library Management.
//

import SwiftUI
import UniformTypeIdentifiers
import UIKit

private struct MobileExportShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct MobileImportPreviewItem: Identifiable {
    let id = UUID()
    let treeCount: Int
    let packageRoot: URL
    let stagingURL: URL
}

struct MobileLibraryManagementView: View {
    @Environment(DemoLibrary.self) private var library

    @State private var confirmReset = false
    @State private var confirmClearPhotos = false
    @State private var confirmReplaceICloud = false
    @State private var isImportPickerPresented = false
    @State private var exportShareItem: MobileExportShareItem?
    @State private var importPreview: MobileImportPreviewItem?
    @State private var exportErrorMessage: String?
    @State private var importErrorMessage: String?
    @State private var moveErrorMessage: String?
    @State private var libraryLocationHint: String?
    @State private var iCloudAvailable = BonsaiWorldICloudLibrary.cachedLibraryRootURL() != nil
    @State private var isMovingToICloud = false
    @State private var backupReminderInterval = MobileLibraryBackupReminder.interval

    var body: some View {
        Form {
            Section {
                LabeledContent("Preference") {
                    Text(libraryLocationCaption)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                LabeledContent("This session") {
                    Text(library.isUsingICloudDrive ? "iCloud" : "This iPhone")
                        .font(FaloTypography.caption)
                        .foregroundStyle(
                            library.isUsingICloudDrive
                                ? BonsaiWorldColors.textSecondary
                                : BonsaiWorldColors.statusAttention
                        )
                }
                Text(library.libraryStoreDiagnosticLine)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                if let warning = library.foreignWriterWarningText {
                    Text(warning)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.statusAttention)
                    Button("Write anyway for 1 minute") {
                        library.allowLibraryWriteDespiteForeignLease()
                    }
                    .foregroundStyle(BonsaiWorldColors.accent)
                }

                Button {
                    Task { await openSharedICloud() }
                } label: {
                    if isMovingToICloud {
                        ProgressView()
                    } else {
                        Text("Open shared iCloud library")
                    }
                }
                .foregroundStyle(
                    iCloudAvailable && !isMovingToICloud
                        ? BonsaiWorldColors.accent
                        : BonsaiWorldColors.textTertiary
                )
                .disabled(!iCloudAvailable || isMovingToICloud)

                if MobileLibraryStore.locationPreference != .iCloud {
                    Button {
                        Task { await prepareMoveToICloud() }
                    } label: {
                        Text("Upload this iPhone library to iCloud")
                    }
                    .foregroundStyle(
                        iCloudAvailable && !isMovingToICloud
                            ? BonsaiWorldColors.accent
                            : BonsaiWorldColors.textTertiary
                    )
                    .disabled(!iCloudAvailable || isMovingToICloud)
                }

                if MobileLibraryStore.locationPreference != .local {
                    Button("Keep library on this iPhone") {
                        switchToLocal()
                    }
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .disabled(isMovingToICloud)
                }
            } header: {
                Text("Library location")
            } footer: {
                Text("Open shared iCloud library reads the Mac library (does not upload this iPhone’s copy). Upload this iPhone library replaces iCloud and should only be used when the phone is the source of truth.")
                    .font(FaloTypography.caption)
            }

            Section {
                Button("Save a backup (ZIP)…") {
                    exportLibrary()
                }
                .foregroundStyle(BonsaiWorldColors.accent)

                if MobileLibraryBackupReminder.isDue {
                    Text("Backup reminder: save a ZIP of this library.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.statusAttention)
                }

                Picker("Backup reminder", selection: $backupReminderInterval) {
                    ForEach(MobileLibraryBackupReminderInterval.allCases) { interval in
                        Text(interval.title).tag(interval)
                    }
                }
                .onChange(of: backupReminderInterval) { _, newValue in
                    MobileLibraryBackupReminder.interval = newValue
                }

                Button("Load a backup (ZIP)…") {
                    isImportPickerPresented = true
                }
                .foregroundStyle(BonsaiWorldColors.accent)

                Button("Clear Photos", role: .destructive) {
                    confirmClearPhotos = true
                }

                Button("Empty Personal Library", role: .destructive) {
                    confirmReset = true
                }
            } header: {
                Text("Backup & reset")
            } footer: {
                Text(libraryManagementFooter)
                    .font(FaloTypography.caption)
            }

            if let libraryLocationHint {
                Section {
                    Text(libraryLocationHint)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.statusAttention)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Library Management")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            backupReminderInterval = MobileLibraryBackupReminder.interval
            switch await BonsaiWorldICloudLibrary.resolveLibraryRootURL() {
            case .available: iCloudAvailable = true
            case .unavailable: iCloudAvailable = false
            case .timedOut: break
            }
        }
        .sheet(item: $exportShareItem) { item in
            MobileShareSheet(items: [item.url]) {
                exportShareItem = nil
            }
        }
        .sheet(item: $importPreview) { preview in
            MobileLibraryImportPreviewView(
                treeCount: preview.treeCount,
                onCancel: {
                    try? FileManager.default.removeItem(at: preview.stagingURL)
                    importPreview = nil
                },
                onConfirm: { sections in
                    applyImport(
                        packageRoot: preview.packageRoot,
                        sections: sections,
                        stagingURL: preview.stagingURL
                    )
                }
            )
        }
        .fileImporter(
            isPresented: $isImportPickerPresented,
            allowedContentTypes: [.zip, .folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                beginImportPreview(from: url)
            case .failure(let error):
                importErrorMessage = error.localizedDescription
            }
        }
        .alert("Export failed", isPresented: Binding(
            get: { exportErrorMessage != nil },
            set: { if !$0 { exportErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { exportErrorMessage = nil }
        } message: {
            Text(exportErrorMessage ?? "")
        }
        .alert("Import failed", isPresented: Binding(
            get: { importErrorMessage != nil },
            set: { if !$0 { importErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { importErrorMessage = nil }
        } message: {
            Text(importErrorMessage ?? "")
        }
        .alert("Could not move library", isPresented: Binding(
            get: { moveErrorMessage != nil },
            set: { if !$0 { moveErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { moveErrorMessage = nil }
        } message: {
            Text(moveErrorMessage ?? "")
        }
        .confirmationDialog(
            "Replace the iCloud library?",
            isPresented: $confirmReplaceICloud,
            titleVisibility: .visible
        ) {
            Button("Replace iCloud Library", role: .destructive) {
                Task { await performMoveToICloud() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("iCloud already has a library (for example from Mac). This replaces it with the library on this iPhone.")
        }
        .confirmationDialog(
            "Clear all photos?",
            isPresented: $confirmClearPhotos,
            titleVisibility: .visible
        ) {
            Button("Clear Photos", role: .destructive) {
                library.clearAllPhotos()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes every photo from Trees, Seeds, and Yamadori Finds on this device. Other data stays.")
        }
        .confirmationDialog(
            "Empty Personal Library?",
            isPresented: $confirmReset,
            titleVisibility: .visible
        ) {
            Button("Empty Library", role: .destructive) {
                library.acknowledgeEmptyTreesLibrary()
                library.resetLibraryToEmpty()
                libraryLocationHint = "Personal library emptied. Knowledge and reference data were kept."
            }
            Button("Reset to iCloud") {
                Task { await openSharedICloud() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes trees, pots, collections, yamadori, seeds, nursery, work, tasks, locations, gardens, and photos on this iPhone. Knowledge, Reference Data, and Pot Brands stay. Empty only changes this iPhone — not Mac’s iCloud library.")
        }
    }

    private var libraryLocationCaption: String {
        switch MobileLibraryStore.locationPreference {
        case .iCloud:
            return iCloudAvailable ? "iCloud Drive" : "iCloud (unavailable)"
        case .local:
            return "This iPhone"
        case .undecided:
            return "Not chosen"
        }
    }

    private var libraryManagementFooter: String {
        let locationLine: String
        if MobileLibraryStore.locationPreference == .iCloud {
            locationLine = "Shared with Mac via iCloud when both use the same Apple ID. Avoid editing on both at once."
        } else {
            locationLine = "Library stays on this iPhone until you move it to iCloud."
        }
        return "\(locationLine) Save backup writes Bonsai World Library yyyy-MM-dd.zip. Load backup lets you uncheck areas. Empty Personal keeps Reference Data and Pot Brands."
    }

    @MainActor
    private func openSharedICloud() async {
        guard !isMovingToICloud else { return }
        isMovingToICloud = true
        defer { isMovingToICloud = false }
        switch await BonsaiWorldICloudLibrary.resolveLibraryRootURL() {
        case .available:
            iCloudAvailable = true
        case .unavailable:
            iCloudAvailable = false
            moveErrorMessage = "iCloud Drive is not available on this iPhone."
            return
        case .timedOut:
            break
        }
        do {
            try await library.openSharedICloudLibrary(forceRedownloadTrees: true)
            libraryLocationHint = "Opening iCloud (Mac library). Waiting for trees…"
        } catch {
            moveErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func prepareMoveToICloud() async {
        guard iCloudAvailable, !isMovingToICloud else { return }
        isMovingToICloud = true
        defer { isMovingToICloud = false }
        if await DemoLibrary.iCloudPackageHasTrees() {
            confirmReplaceICloud = true
            return
        }
        await performMoveToICloud()
    }

    @MainActor
    private func performMoveToICloud() async {
        isMovingToICloud = true
        defer { isMovingToICloud = false }
        do {
            try await library.moveLocalLibraryToICloud()
            libraryLocationHint = "Library is on iCloud. Mac can open the same library with the same Apple ID."
        } catch {
            moveErrorMessage = error.localizedDescription
        }
    }

    private func switchToLocal() {
        MobileLibraryStore.locationPreference = .local
        libraryLocationHint = "Opening the library on this iPhone…"
        NotificationCenter.default.post(name: .bonsaiMobileLibraryLocationDidChange, object: nil)
    }

    private func exportLibrary() {
        do {
            let url = try library.prepareLibraryExportPackage()
            exportShareItem = MobileExportShareItem(url: url)
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    private func beginImportPreview(from url: URL) {
        do {
            let preview = try library.previewLibraryImport(from: url)
            importPreview = MobileImportPreviewItem(
                treeCount: preview.treeCount,
                packageRoot: preview.packageRoot,
                stagingURL: preview.staging
            )
        } catch {
            importErrorMessage = error.localizedDescription
        }
    }

    private func applyImport(
        packageRoot: URL,
        sections: Set<MobileLibraryRestoreSection>,
        stagingURL: URL
    ) {
        defer {
            try? FileManager.default.removeItem(at: stagingURL)
            importPreview = nil
        }
        do {
            try library.applyLibraryImport(packageRoot: packageRoot, sections: sections)
            libraryLocationHint = sections.count == MobileLibraryRestoreSection.allCases.count
                ? "Backup loaded. Everything now lives in this library."
                : "Selected areas loaded into this library."
        } catch {
            importErrorMessage = error.localizedDescription
        }
    }
}
