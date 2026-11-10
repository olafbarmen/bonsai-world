//
//  MobileCatalogAdoptionChoiceView.swift
//  Bonsai World
//
//  Shown when iCloud offers an empty or much smaller Trees.json than this phone.
//  The grower must choose before anything is overwritten.
//

import SwiftUI
import UniformTypeIdentifiers

struct MobileCatalogAdoptionChoiceView: View {
    @Environment(DemoLibrary.self) private var library

    @State private var confirmEmpty = false
    @State private var statusMessage: String?
    @State private var isBusy = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(headline)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                }

                if let statusMessage {
                    Section {
                        Text(statusMessage)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.statusAttention)
                            .listRowBackground(BonsaiWorldColors.surface)
                    }
                }

                Section {
                    Button {
                        Task { await waitForICloud() }
                    } label: {
                        Label("Wait for iCloud", systemImage: "icloud")
                            .font(FaloTypography.caption.weight(.semibold))
                            .foregroundStyle(BonsaiWorldColors.accent)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                    .disabled(isBusy)

                    Button {
                        Task { await restoreBackup() }
                    } label: {
                        Label("Restore Backup…", systemImage: "doc.zipper")
                            .font(FaloTypography.caption.weight(.semibold))
                            .foregroundStyle(BonsaiWorldColors.accent)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                    .disabled(isBusy)

                    Button {
                        confirmEmpty = true
                    } label: {
                        Label("Continue with empty library", systemImage: "trash")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                    .disabled(isBusy)
                } footer: {
                    Text("Nothing is overwritten until you choose. Keep library on this iPhone stays under Settings → Library Management.")
                        .font(FaloTypography.caption)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Catalog choice")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Replace with empty library?",
                isPresented: $confirmEmpty,
                titleVisibility: .visible
            ) {
                Button("Continue with empty library", role: .destructive) {
                    library.confirmPendingCatalogAdoption()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This phone still has trees in memory or evidence of a fuller catalog. Continuing replaces them with the cloud catalog.")
            }
        }
        .tint(BonsaiWorldColors.accent)
        .preferredColorScheme(.light)
    }

    private var headline: String {
        guard let pending = library.pendingCatalogAdoption else {
            return "Choose what to do with the shared catalog."
        }
        switch pending.reason {
        case .incomingEmpty:
            return "iCloud offered an empty tree list. This phone still has \(library.trees.count) trees. Choose before anything is replaced."
        case .incomingShrink:
            return "iCloud offered \(pending.incomingTrees.count) trees. This phone has \(library.trees.count). Choose before replacing."
        case .unreadWhileEvidence:
            return "The shared tree list is not ready yet. Choose what to do."
        }
    }

    @MainActor
    private func waitForICloud() async {
        isBusy = true
        defer { isBusy = false }
        library.declinePendingCatalogAdoption()
        library.pullSharedLibraryFromCloud(forceReload: true)
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        if library.pendingCatalogAdoption != nil {
            statusMessage = "Still a conflict. Keep waiting, or restore a backup."
        }
    }

    @MainActor
    private func restoreBackup() async {
        // Import uses the document picker on iPhone via Library Management path when available.
        // Surface a clear next step — full ZIP import lives in Settings → Library Management.
        statusMessage = "Open Settings → Library Management → Import Library to restore a ZIP."
    }
}
