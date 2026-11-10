//
//  LibraryBackupReminderSheet.swift
//  Bonsai World
//
//  Launch modal when a ZIP backup is due — grower must choose an action.
//

import SwiftUI

struct LibraryBackupReminderSheet: View {
    var onSaveBackup: () async -> Void
    var onNotThisTime: () -> Void
    var onPostpone: () -> Void
    var onOpenSettings: () -> Void

    @State private var isSaving = false

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.large) {
            Text("Library backup reminder")
                .font(FaloTypography.headline)

            Text("It is time to save a ZIP of your library. Choose what to do — the backup file keeps your trees, pots, seeds, yamadori, collections, tasks, and the rest of your data.")
                .font(FaloTypography.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: FaloSpacing.small) {
                Button {
                    Task {
                        isSaving = true
                        await onSaveBackup()
                        isSaving = false
                    }
                } label: {
                    labelRow(title: "Save backup…", systemImage: "doc.zipper")
                }
                .buttonStyle(.borderedProminent)
                .disabled(isSaving)

                Button {
                    onNotThisTime()
                } label: {
                    labelRow(title: "Not this time", systemImage: "xmark.circle")
                }
                .buttonStyle(.bordered)
                .disabled(isSaving)

                Button {
                    onPostpone()
                } label: {
                    labelRow(title: "Postpone for 1 week", systemImage: "clock")
                }
                .buttonStyle(.bordered)
                .disabled(isSaving)

                Button {
                    onOpenSettings()
                } label: {
                    labelRow(title: "Reminder settings…", systemImage: "gearshape")
                }
                .buttonStyle(.bordered)
                .disabled(isSaving)
            }
            .frame(maxWidth: .infinity)

            if isSaving {
                HStack(spacing: FaloSpacing.small) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Saving backup…")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(FaloSpacing.xLarge)
        .frame(width: 440)
        .interactiveDismissDisabled(true)
    }

    private func labelRow(title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
