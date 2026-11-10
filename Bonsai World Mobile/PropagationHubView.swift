//
//  PropagationHubView.swift
//  Bonsai World
//
//  Field Propagation hub — Mac Nursery titles: Cuttings / Air Layers.
//

import SwiftUI

struct PropagationHubView: View {
    @Environment(DemoLibrary.self) private var library

    var body: some View {
        List {
            Section("Nursery") {
                NavigationLink(value: MobileRoute.nurseryPropagationList(.cutting)) {
                    kindRow(
                        title: NurseryPropagationKind.cutting.title,
                        active: library.nurseryPropagationProjects(kind: .cutting).filter(\.isActive).count,
                        total: library.nurseryPropagationProjects(kind: .cutting).count
                    )
                }
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel(NurseryPropagationKind.cutting.title)

                NavigationLink(value: MobileRoute.nurseryPropagationList(.airLayer)) {
                    kindRow(
                        title: NurseryPropagationKind.airLayer.title,
                        active: library.nurseryPropagationProjects(kind: .airLayer).filter(\.isActive).count,
                        total: library.nurseryPropagationProjects(kind: .airLayer).count
                    )
                }
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel(NurseryPropagationKind.airLayer.title)
            }

            Section("Handbook") {
                NavigationLink(value: MobileRoute.handbookChapter(.propagation)) {
                    Text("Propagation")
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .listRowBackground(BonsaiWorldColors.surface)

                NavigationLink(value: MobileRoute.handbookChapter(.airLayering)) {
                    Text("Air Layering")
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Propagation")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: "Propagation",
                    message: NurseryPropagationKind.sharedTrackerHonestyLine
                )
            }
        }
    }

    private func kindRow(title: String, active: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text("\(active) active · \(total) total")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
    }
}

#Preview {
    NavigationStack {
        PropagationHubView()
    }
    .environment(DemoLibrary.preview)
}
