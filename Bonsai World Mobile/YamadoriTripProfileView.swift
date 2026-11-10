//
//  YamadoriTripProfileView.swift
//  Bonsai World
//
//  Trip shell — name, Wild Site map, Finds, Add Find, Edit Trip.
//

import SwiftUI

struct YamadoriTripProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let tripID: UUID
    var onCreatedFind: ((UUID) -> Void)? = nil

    @State private var isShowingAddFind = false
    @State private var isShowingEditTrip = false
    @State private var pendingCreatedFindID: UUID?
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var didLoadSite = false
    @State private var confirmDeleteTrip = false

    private var trip: Yamadori? { library.yamadoriTrip(id: tripID) }

    var body: some View {
        Group {
            if let trip {
                profileList(trip)
            } else {
                ContentUnavailableView("Yamadori not found", systemImage: "leaf.circle")
            }
        }
        .onAppear { loadSiteIfNeeded() }
        .onChange(of: tripID) { _, _ in
            didLoadSite = false
            loadSiteIfNeeded()
        }
    }

    private func profileList(_ trip: Yamadori) -> some View {
        let finds = library.finds(forYamadoriID: trip.id)
        return List {
            Section {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(trip.displayName.isEmpty ? "Yamadori" : trip.displayName)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if let tripDate = trip.tripDate {
                        Text(tripDate, style: .date)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
                .padding(.vertical, FaloSpacing.small)
                .listRowBackground(BonsaiWorldColors.surface)

                Button("Edit Trip") {
                    isShowingEditTrip = true
                }
                .font(FaloTypography.caption)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Edit Trip")
            }

            Section {
                MobileYamadoriMapCard(
                    latitude: $latitude,
                    longitude: $longitude,
                    primaryTitle: trip.displayName.isEmpty ? "Wild Site" : trip.displayName
                )
                .listRowBackground(BonsaiWorldColors.surface)

                Button("Save Site") {
                    library.updateYamadoriTripSite(id: tripID, latitude: latitude, longitude: longitude)
                }
                .font(FaloTypography.caption.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Save Site")
            } header: {
                Text("Wild Site")
                    .font(FaloCardTypography.sectionTitle)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .textCase(nil)
            }

            Section {
                if finds.isEmpty {
                    Text("No Finds yet")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(finds) { find in
                        NavigationLink(value: MobileRoute.yamadoriFind(find.id)) {
                            findRow(find)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }

                Button("Add Find") {
                    isShowingAddFind = true
                }
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Add Find")
            } header: {
                Text("Finds")
                    .font(FaloCardTypography.sectionTitle)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .textCase(nil)
            }

            Section {
                Button("Delete Trip", role: .destructive) {
                    confirmDeleteTrip = true
                }
                .font(FaloTypography.caption)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Delete Trip")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Yamadori")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isShowingEditTrip, onDismiss: {
            didLoadSite = false
            loadSiteIfNeeded()
        }) {
            EditYamadoriTripView(tripID: tripID)
        }
        .sheet(isPresented: $isShowingAddFind, onDismiss: {
            if let id = pendingCreatedFindID {
                pendingCreatedFindID = nil
                onCreatedFind?(id)
            }
        }) {
            NewYamadoriFindView(tripID: tripID) { findID in
                pendingCreatedFindID = findID
            }
        }
        .confirmationDialog(
            "Delete this Yamadori?",
            isPresented: $confirmDeleteTrip,
            titleVisibility: .visible
        ) {
            Button("Delete Trip and Finds", role: .destructive) {
                library.deleteYamadoriTrip(id: tripID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes the trip and all Finds on it.")
        }
    }

    private func findRow(_ find: YamadoriFind) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            if let imageID = find.primaryImageID ?? find.imageIDs.first {
                MobileAssetImage(imageID: imageID)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(find.displayName.isEmpty ? find.yamadoriCode : find.displayName)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text("\(find.yamadoriCode) · \(find.status.title)")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: 0)
            if find.hasCoordinates {
                Image(systemName: "mappin.circle.fill")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .accessibilityLabel("Has map pin")
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
    }

    private func loadSiteIfNeeded() {
        guard !didLoadSite, let trip else { return }
        latitude = trip.latitude
        longitude = trip.longitude
        didLoadSite = true
    }
}

#Preview {
    NavigationStack {
        YamadoriTripProfileView(tripID: UUID())
    }
    .environment(DemoLibrary.preview)
}
