//
//  EmptyTreesLibraryChoiceView.swift
//  Bonsai World
//
//  Shown when the open library has no trees. The grower chooses the next step —
//  the app does not invent a catalog on its own.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct EmptyTreesLibraryChoiceView: View {
    @Environment(LibraryService.self) private var libraryService
    @Environment(StorageService.self) private var storageService
    @Environment(TreeService.self) private var treeService
    @Environment(UserProfileStore.self) private var userProfile
    @Environment(AppState.self) private var appState

    var onContinueEmpty: () -> Void

    @State private var statusMessage: String?
    @State private var isBusy = false
    @State private var confirmContinueEmpty = false

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.large) {
            Text(titleText)
                .font(FaloTypography.headline)

            Text(bodyText)
                .font(FaloTypography.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let statusMessage {
                Text(statusMessage)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.statusAttention)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                if treeService.pendingCatalogAdoption != nil, !treeService.trees.isEmpty {
                    choiceButton(
                        title: "Keep this Mac’s trees (\(treeService.trees.count))",
                        subtitle: "Do not replace with the smaller catalog. Stay on what you have open."
                    ) {
                        await keepMacCatalog()
                    }
                }

                choiceButton(
                    title: "Wait for iCloud",
                    subtitle: "Ask iCloud for Trees.json, then check again."
                ) {
                    await waitForICloud()
                }

                choiceButton(
                    title: "Restore Backup…",
                    subtitle: "Load a ZIP safety copy into the open library."
                ) {
                    await restoreBackup()
                }

                choiceButton(
                    title: "Choose a Bonsai World Library folder on this Mac.",
                    subtitle: "Open another library package on this Mac."
                ) {
                    await openAnotherFolder()
                }

                choiceButton(
                    title: "Continue with empty library",
                    subtitle: "Stay on this library with no trees."
                ) {
                    // Already empty in memory — leave without a second confirm.
                    // Confirm only when adopting empty would drop trees still shown.
                    if treeService.pendingCatalogAdoption != nil
                        || !treeService.trees.isEmpty {
                        confirmContinueEmpty = true
                    } else {
                        adoptOrContinueEmpty()
                    }
                }
            }

            if isBusy {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(FaloSpacing.large)
        .frame(width: 420)
        .disabled(isBusy)
        .confirmationDialog(
            "Replace with empty library?",
            isPresented: $confirmContinueEmpty,
            titleVisibility: .visible
        ) {
            Button("Continue with empty library", role: .destructive) {
                adoptOrContinueEmpty()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("There is evidence of trees or photos in this library. Continuing replaces the tree list with an empty catalog.")
        }
    }

    private var titleText: String {
        if treeService.pendingCatalogAdoption != nil {
            return "Catalog choice"
        }
        return "No trees found"
    }

    private var bodyText: String {
        if let pending = treeService.pendingCatalogAdoption {
            switch pending.reason {
            case .incomingEmpty:
                return "A new catalog would replace \(treeService.trees.count) trees with none. Choose before anything is overwritten."
            case .incomingShrink:
                return "A new catalog has \(pending.incomingTrees.count) trees; this Mac has \(treeService.trees.count). Choose before replacing."
            case .unreadWhileEvidence:
                return "The tree list is not ready yet. Choose what to do."
            }
        }
        return "The open library has no trees. Choose what to do."
    }

    private func adoptOrContinueEmpty() {
        if treeService.pendingCatalogAdoption != nil {
            treeService.confirmPendingCatalogAdoption()
        }
        onContinueEmpty()
    }

    @MainActor
    private func keepMacCatalog() async {
        treeService.declinePendingCatalogAdoption()
        statusMessage = nil
        onContinueEmpty()
    }

    private func choiceButton(
        title: String,
        subtitle: String,
        action: @escaping () async -> Void
    ) -> some View {
        Button {
            Task { await action() }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(FaloTypography.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                Text(subtitle)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(FaloSpacing.medium)
            .background {
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .fill(Color.primary.opacity(0.03))
            }
            .overlay {
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func waitForICloud() async {
        isBusy = true
        statusMessage = nil
        defer { isBusy = false }

        guard let root = storageService.libraryPackageRootURL else {
            statusMessage = "No library is open."
            return
        }

        for relative in [
            LibraryPackageLayout.treesFileName,
            LibraryPackageLayout.treesCatalogZipFileName,
            LibraryPackageLayout.catalogSyncStampFileName
        ] {
            UbiquitousDownload.request(root.appendingPathComponent(relative))
        }

        try? await Task.sleep(nanoseconds: 2_000_000_000)
        treeService.reload()
        if treeService.trees.isEmpty {
            libraryService.notifyLibraryContentsChanged()
        }

        if treeService.trees.isEmpty {
            statusMessage = "Still no trees. Keep waiting, or choose another option."
        }
    }

    @MainActor
    private func restoreBackup() async {
        guard let currentRoot = storageService.libraryPackageRootURL,
              storageService.libraryPackageExists()
        else {
            statusMessage = LibraryImportError.noOpenLibrary.errorDescription
            return
        }

        guard let zipURL = await ImportFilePanel.chooseFile(
            contentTypes: [UTType(filenameExtension: "zip") ?? .archive],
            prompt: "Choose ZIP"
        ) else { return }

        isBusy = true
        statusMessage = "Loading backup…"
        defer { isBusy = false }

        do {
            _ = try await Task.detached(priority: .userInitiated) {
                try LibraryImportService.replaceOpenLibrary(
                    fromZip: zipURL,
                    currentLibraryRoot: currentRoot
                )
            }.value
            libraryService.notifyLibraryContentsChanged()
            userProfile.reloadProfileAfterLibraryReplace(storageService)
            appState.selectSection(.dashboard)
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    @MainActor
    private func openAnotherFolder() async {
        statusMessage = nil
        do {
            let previousRoot = storageService.libraryPackageExists()
                ? storageService.libraryPackageRootURL
                : nil
            let url = try await libraryService.pickExistingLibraryFolder()
            isBusy = true
            defer { isBusy = false }
            _ = try libraryService.openExistingLibrary(at: url)
            libraryService.notifyLibraryContentsChanged()
            appState.selectSection(.dashboard)
            if let previousRoot {
                Task.detached(priority: .utility) {
                    _ = try? LibrarySafetyBackupService.writeAutomaticZip(
                        libraryRootURL: previousRoot,
                        reason: "before-open-library"
                    )
                }
            }
        } catch LibraryError.folderPickerCancelled {
            return
        } catch {
            statusMessage = error.localizedDescription
        }
    }
}
