//
//  MobileLibraryBackupReminderSheet.swift
//  Bonsai World
//
//  Launch modal when a ZIP backup is due — Mac parity.
//

import SwiftUI

struct MobileLibraryBackupReminderSheet: View {
    var onSaveBackup: () async -> Void
    var onNotThisTime: () -> Void
    var onPostpone: () -> Void
    var onOpenSettings: () -> Void

    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                Text("It is time to save a ZIP of your library. Choose what to do — the backup file keeps your trees, pots, seeds, yamadori, collections, tasks, and the rest of your data.")
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                VStack(spacing: FaloSpacing.small) {
                    Button {
                        Task {
                            isSaving = true
                            await onSaveBackup()
                            isSaving = false
                        }
                    } label: {
                        Label("Save backup…", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isSaving)

                    Button {
                        onNotThisTime()
                    } label: {
                        Label("Not this time", systemImage: "xmark.circle")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isSaving)

                    Button {
                        onPostpone()
                    } label: {
                        Label("Postpone for 1 week", systemImage: "clock")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isSaving)

                    Button {
                        onOpenSettings()
                    } label: {
                        Label("Reminder settings…", systemImage: "gearshape")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isSaving)
                }

                if isSaving {
                    ProgressView("Saving backup…")
                }

                Spacer(minLength: 0)
            }
            .padding(FaloSpacing.large)
            .navigationTitle("Library backup reminder")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(true)
        }
    }
}
