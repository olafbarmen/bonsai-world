//
//  SpeciesLibraryView.swift
//  Bonsai World
//
//  Knowledge → Species Library — search + category-sectioned list of Species Profiles.
//  List sits in an inset raised panel on warm canvas (same rhythm as My Trees table).
//

import SwiftUI

struct SpeciesLibraryView: View {
    @Environment(AppState.self) private var appState

    @State private var searchText = ""

    private var groupedProfiles: [(category: SpeciesLibraryCategory, profiles: [SpeciesProfile])] {
        SpeciesProfileCatalog.groupedMatching(search: searchText)
    }

    private var flatProfiles: [SpeciesProfile] {
        groupedProfiles.flatMap(\.profiles)
    }

    var body: some View {
        @Bindable var appState = appState
        let panelShape = RoundedRectangle(cornerRadius: FaloRadius.large, style: .continuous)

        VStack(spacing: 0) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                TextField("Search scientific or common name", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            .padding(.horizontal, FaloSpacing.large)
            .padding(.vertical, FaloSpacing.medium)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(groupedProfiles, id: \.category) { group in
                        Text(group.category.title)
                            .font(FaloCardTypography.sectionTitle)
                            .tracking(FaloCardTypography.sectionTitleTracking)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, FaloSpacing.small)
                            .padding(.top, FaloSpacing.small)
                            .padding(.bottom, FaloSpacing.xSmall)

                        ForEach(group.profiles) { profile in
                            speciesRow(
                                profile,
                                showsDivider: profile.id != group.profiles.last?.id
                            )
                        }
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.small)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(BonsaiWorldColors.raisedSurface, in: panelShape)
            .overlay {
                if flatProfiles.isEmpty {
                    ContentUnavailableView(
                        "No Species Profiles",
                        systemImage: "leaf",
                        description: Text(
                            searchText.isEmpty
                                ? "Species profiles will appear here as they are published."
                                : "No profile matches that search."
                        )
                    )
                }
            }
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.bottom, FaloSpacing.medium)
        }
        .faloWorkspaceCanvas()
        .onAppear {
            if appState.selectedSpeciesProfileID == nil {
                appState.selectedSpeciesProfileID = flatProfiles.first?.id
            }
        }
    }
}

// MARK: - Row

extension SpeciesLibraryView {
    private func speciesRow(_ profile: SpeciesProfile, showsDivider: Bool) -> some View {
        let selected = appState.selectedSpeciesProfileID == profile.id
        return Button {
            appState.selectedSpeciesProfileID = profile.id
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: "leaf")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
                    .frame(width: 18, height: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.scientificName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(2)
                    Text(profile.primaryCommonName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(FaloSpacing.small)
            .background(
                selected ? BonsaiWorldColors.accentSubtle : Color.clear,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(BonsaiWorldColors.border.opacity(0.55))
                        .frame(height: 1)
                        .padding(.leading, FaloSpacing.small)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(profile.scientificName), \(profile.primaryCommonName)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
