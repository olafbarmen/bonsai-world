//
//  MobileSpeciesLibraryViews.swift
//  Bonsai World
//

import SwiftUI

struct MobileSpeciesLibraryView: View {
    @State private var searchText = ""

    private var groups: [(category: SpeciesLibraryCategory, profiles: [SpeciesProfile])] {
        SpeciesProfileCatalog.groupedMatching(search: searchText)
    }

    var body: some View {
        List {
            if groups.isEmpty {
                ContentUnavailableView(
                    "No Species Profiles",
                    systemImage: "leaf",
                    description: Text(
                        searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? "Species profiles will appear here as they are published."
                            : "No profile matches that search."
                    )
                )
            } else {
                ForEach(groups, id: \.category) { group in
                    Section(group.category.title) {
                        ForEach(group.profiles) { profile in
                            NavigationLink(value: MobileRoute.speciesProfile(profile.id)) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(profile.scientificName)
                                        .font(FaloTypography.caption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    Text(profile.primaryCommonName)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                }
                            }
                            .listRowBackground(BonsaiWorldColors.surface)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .searchable(text: $searchText, prompt: "Search scientific or common name")
        .navigationTitle("Species Library")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MobileSpeciesProfileView: View {
    let profileID: UUID

    private var profile: SpeciesProfile? {
        SpeciesProfileCatalog.profile(id: profileID)
    }

    var body: some View {
        Group {
            if let profile {
                ScrollView {
                    VStack(alignment: .leading, spacing: FaloSpacing.large) {
                        header(profile)

                        VStack(spacing: FaloSpacing.small) {
                            SpeciesCollapseBox(
                                title: "Quick Reference",
                                excerpt: profile.summaryLine,
                                systemImage: "leaf"
                            ) {
                                quickReference(profile)
                            }

                            SpeciesCollapseBox(
                                title: "Important Species Principle",
                                excerpt: profile.principleNote,
                                systemImage: "leaf"
                            ) {
                                Text(profile.principleNote)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            ForEach(profile.sections) { section in
                                SpeciesCollapseBox(
                                    title: section.title,
                                    excerpt: section.paragraphs.first ?? section.bullets.first ?? "",
                                    systemImage: "leaf"
                                ) {
                                    sectionBody(section)
                                }
                            }

                            SpeciesCollapseBox(
                                title: "Sources",
                                excerpt: profile.sourcesNote,
                                systemImage: "book.closed"
                            ) {
                                Text(profile.sourcesNote)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(FaloSpacing.large)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(BonsaiWorldColors.canvas)
                .navigationTitle(profile.scientificName)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView("Select a Species", systemImage: "leaf", description: Text("Choose a species profile from the list."))
                    .navigationTitle("Species Library")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private func header(_ profile: SpeciesProfile) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(profile.scientificName)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(profile.primaryCommonName)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Text("\(profile.family) · \(profile.plantType)")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            Text("Origin: \(profile.originSummary)")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            Text(profile.summaryLine)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
    }

    private func sectionBody(_ section: SpeciesProfileSection) -> some View {
        let isTaxonomic = section.title.localizedCaseInsensitiveContains("Taxonomic")
        let color = isTaxonomic ? BonsaiWorldColors.textSecondary : BonsaiWorldColors.textPrimary
        return VStack(alignment: .leading, spacing: FaloSpacing.small) {
            ForEach(section.paragraphs, id: \.self) { paragraph in
                Text(paragraph)
                    .font(FaloTypography.caption)
                    .foregroundStyle(color)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(section.bullets, id: \.self) { bullet in
                Text("· \(bullet)")
                    .font(FaloTypography.caption)
                    .foregroundStyle(color)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func quickReference(_ profile: SpeciesProfile) -> some View {
        let traits = profile.traits
        return VStack(alignment: .leading, spacing: FaloSpacing.large) {
            referenceGroup(
                title: "Bonsai characteristics",
                rows: [
                    ("Bonsai suitability", traits.bonsaiSuitability),
                    ("Difficulty", traits.difficulty),
                    ("Beginner suitability", traits.beginnerSuitability),
                ]
            )
            referenceGroup(
                title: "Growth and development",
                rows: [
                    ("Growth", traits.growthStrength),
                    ("Growth speed", traits.growthSpeed),
                    (profile.foliageSizeLabel, traits.leafSize),
                    (profile.foliageReductionLabel, traits.foliageReduction),
                    ("Ramification", traits.ramificationPotential),
                    ("Back-budding", traits.backBudding),
                    ("Root development", traits.rootDevelopment),
                    ("Nebari", traits.nebariPotential),
                    ("Trunk development", traits.trunkDevelopment),
                    ("Bark development", traits.barkDevelopment),
                ]
            )
            referenceGroup(
                title: "Climate and hardiness",
                rows: [
                    ("Winter dormancy", traits.winterDormancyRequired ? "Required" : "Not required"),
                    ("Winter hardiness", traits.winterHardiness),
                    ("Root frost sensitivity", traits.rootFrostSensitivity),
                ]
            )
            referenceGroup(
                title: "Practical cultivation",
                rows: [
                    ("Wiring", traits.wiring),
                    ("Defoliation", traits.defoliation),
                ]
            )
        }
    }

    private func referenceGroup(title: String, rows: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(title)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            ForEach(rows, id: \.0) { row in
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.0)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text(row.1)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct SpeciesCollapseBox<Content: View>: View {
    let title: String
    var excerpt: String = ""
    var systemImage: String = "leaf"
    @ViewBuilder var content: () -> Content

    var body: some View {
        DisclosureGroup {
            content()
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.xSmall)
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if !excerpt.isEmpty {
                        Text(excerpt)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(FaloSpacing.medium)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }
}
