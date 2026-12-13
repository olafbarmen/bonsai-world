//
//  MobileLibraryView.swift
//  Bonsai World
//
//  Every Library destination that already has an iPhone page.
//

import SwiftUI

struct MobileLibraryDestination: Identifiable {
    let route: MobileRoute
    let title: String
    let subtitle: String

    var id: String { title }
}

struct MobileLibraryView: View {
    @Environment(DemoLibrary.self) private var library

    static func destinations(imagesCaption: String) -> [MobileLibraryDestination] {
        [
            MobileLibraryDestination(route: .images, title: "Images", subtitle: imagesCaption),
            MobileLibraryDestination(
                route: .bonsai(nil),
                title: "BonsAI",
                subtitle: BonsAIAPIConfiguration.hasUsableAPIKey ? "Ready" : "Needs API key"
            ),
            MobileLibraryDestination(route: .handbook, title: "Bonsai Handbook", subtitle: "Reading"),
            MobileLibraryDestination(route: .careCalendar, title: "Care Calendar", subtitle: "This year"),
            MobileLibraryDestination(route: .speciesLibrary, title: "Species Library", subtitle: "Species"),
            MobileLibraryDestination(route: .fertilizerGuides, title: "Fertilizer Guides", subtitle: "Guides"),
            MobileLibraryDestination(route: .seedStratification, title: "Seed Stratification", subtitle: "Seeds")
        ]
    }

    private var destinations: [MobileLibraryDestination] {
        let count = library.orderedImageAssets.count
        let imagesCaption = count == 1 ? "1 Photo" : "\(count) Photos"
        let caption = count == 0 ? "Empty" : imagesCaption
        return Self.destinations(imagesCaption: caption)
    }

    var body: some View {
        List(destinations) { item in
            NavigationLink(value: item.route) {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(item.title)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(item.subtitle)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                .padding(.vertical, FaloSpacing.xSmall)
            }
            .listRowBackground(BonsaiWorldColors.surface)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Library")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: "Library",
                    message: "Images, the handbook, Care Calendar, Species Library, Fertilizer Guides, and Seed Stratification. Open a row to go there."
                )
            }
        }
    }
}
