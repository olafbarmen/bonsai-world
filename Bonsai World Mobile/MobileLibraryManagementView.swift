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
    @State private var isImportPickerPresented = false
    @State private var exportShareItem: MobileExportShareItem?
    @State private var importPreview: MobileImportPreviewItem?
    @State private var exportErrorMessage: String?
    @State private var importErrorMessage: String?
    @State private var libraryLocationHint: String?
    @State private var backupReminderInterval = MobileLibraryBackupReminder.interval
    @State private var keepFullOriginals = LibraryCloudSyncEngine.keepFullOriginalsOnPhone
    @State private var isSyncRefreshing = false
    @State private var syncStatusLine = ""

    var body: some View {
        Form {
            Section {
                LabeledContent("Library") {
                    Text("This iPhone")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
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
            } header: {
                Text("Library location")
            } footer: {
                Text("The library stays on this iPhone. Changes sync with Mac when both use the same iCloud account. Old iCloud Drive library folders are not used.")
                    .font(FaloTypography.caption)
            }

            Section {
                Text(syncStatusLine.isEmpty ? library.cloudSyncStatusSummaryLine : syncStatusLine)
                    .font(FaloTypography.caption)
                    .foregroundStyle(
                        library.cloudSyncLastErrorDescription == nil
                            ? BonsaiWorldColors.textSecondary
                            : BonsaiWorldColors.statusCritical
                    )
                Button {
                    Task {
                        isSyncRefreshing = true
                        await library.fetchCloudSyncNow()
                        syncStatusLine = library.cloudSyncStatusSummaryLine
                        isSyncRefreshing = false
                    }
                } label: {
                    HStack {
                        Text("Sync now")
                        if isSyncRefreshing {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .foregroundStyle(BonsaiWorldColors.accent)
                .disabled(isSyncRefreshing)
            } header: {
                Text("Sync")
            }

            Section {
                Toggle("Keep full photos on this iPhone", isOn: $keepFullOriginals)
                    .onChange(of: keepFullOriginals) { _, newValue in
                        library.keepFullOriginalsOnPhone = newValue
                    }
            } header: {
                Text("Photos on this iPhone")
            } footer: {
                Text(
                    keepFullOriginals
                        ? "Full photo files stay on this iPhone."
                        : "Only thumbnails and previews stay on this iPhone. Full files sync from Mac when needed."
                )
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
            keepFullOriginals = LibraryCloudSyncEngine.keepFullOriginalsOnPhone
            await library.refreshCloudSyncStatusCache()
            syncStatusLine = library.cloudSyncStatusSummaryLine
            MobileLibraryStore.migrateToLocalOnlyLibraryIfNeeded()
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
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes trees, pots, collections, yamadori, seeds, nursery, work, tasks, locations, gardens, and photos on this iPhone. Knowledge, Reference Data, and Pot Brands stay.")
        }
    }

    private var libraryManagementFooter: String {
        "Save a backup writes Bonsai World Library yyyy-MM-dd.zip — same ZIP as Mac. Load backup lets you uncheck areas. Empty Personal keeps Reference Data and Pot Brands."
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
