//
//  NotificationsSettingsView.swift
//  Bonsai World
//
//  Settings → Notifications. Care dates live in Settings → Care.
//

import SwiftUI

struct NotificationsSettingsView: View {
    var body: some View {
        Form {
            Section {
                Text("These preferences are stored on this Mac. Delivery uses the Care notification system when available.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Notifications")
        .padding(FaloSpacing.xLarge)
    }
}
