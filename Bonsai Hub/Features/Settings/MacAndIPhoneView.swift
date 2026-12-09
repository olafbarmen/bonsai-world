//
//  MacAndIPhoneView.swift
//  Bonsai World
//
//  My World → Mac and iPhone — why two devices, one library.
//

import SwiftUI

struct MacAndIPhoneView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text("Built for each other")
                        .font(FaloTypography.headline)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text("One collection — a deeper desk on Mac, a working arm in the garden on iPhone.")
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                paragraph(
                    "Bonsai World is one product on two devices. The same trees, care, photos, and plans — shaped so Mac and iPhone each do what they do best, without leaving either one half-finished."
                )
                paragraph(
                    "Mac is the larger, calmer work surface. It is where deep dives and more complex work feel natural: long lists, shaping, economy, library tools, and the quiet overview of a big collection."
                )
                paragraph(
                    "iPhone is the extended arm in the garden — capture, check, and act where the trees are. It is still standalone: a full local library on the phone, so you are never waiting on a Mac to look something up or note what you did."
                )
                paragraph(
                    "Both keep a complete library on the device. When iCloud is available, record changes move between them — iCloud is transport, not the working disk. Use either alone; use both when you want the desk and the garden to stay in step."
                )
                paragraph(
                    "They were built for each other: same names, same ideas, same respect for offline work. Together they cover the day — from the bench in the yard to the long evening at the Mac."
                )
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .faloScrollSurface()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Mac and iPhone")
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .font(FaloTypography.body)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    MacAndIPhoneView()
}
