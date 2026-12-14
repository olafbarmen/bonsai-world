//
//  MobileMoreView.swift
//  Bonsai World
//
//  More tab — Trees, Care, My World. Field worlds live on Home.
//

import SwiftUI

struct MobileMoreView: View {
    var onOpenSettings: () -> Void

    var body: some View {
        List {
            Section {
                NavigationLink(value: MobileRoute.myTrees) {
                    Label("Trees", systemImage: "leaf.fill")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Trees")
                NavigationLink(value: MobileRoute.care) {
                    Label("Care", systemImage: "drop")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Care")
            }

            Section {
                Button {
                    onOpenSettings()
                } label: {
                    HStack {
                        Label("My World", systemImage: "globe")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("My World")
                .accessibilityHint("Opens My World")
            } footer: {
                Text("Library stays on this device. Export or Import in My World → Library.")
                    .font(FaloTypography.caption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("More")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        MobileMoreView(onOpenSettings: {})
    }
}
