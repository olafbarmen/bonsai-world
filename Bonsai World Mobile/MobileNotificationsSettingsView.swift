//
//  MobileNotificationsSettingsView.swift
//  Bonsai World
//
//  Settings → Notifications — Today Tasks. Care dates live in Settings → Care.
//

import SwiftUI
import UIKit

struct MobileNotificationsSettingsView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.openURL) private var openURL

    @State private var todayTasksEnabled = MobileTodayTasksNotifier.isEnabled

    var body: some View {
        Form {
            Section {
                Toggle("Today Tasks at 07:00", isOn: $todayTasksEnabled)
                    .onChange(of: todayTasksEnabled) { _, newValue in
                        MobileTodayTasksNotifier.isEnabled = newValue
                        library.refreshTodayTasksNotification()
                    }
                Button("Open Notification Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .foregroundStyle(BonsaiWorldColors.accent)
            } header: {
                sectionTitle("This iPhone")
            } footer: {
                Text("When on, Bonsai World sends a local reminder at 07:00 if there are tasks due today.")
                    .font(FaloTypography.caption)
            }

            Section {
                Text("These preferences are stored on this device. Delivery uses the Care notification system when available.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(FaloTypography.sectionHeading)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .textCase(nil)
    }
}
