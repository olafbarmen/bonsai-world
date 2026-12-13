//
//  GardenProfileView.swift
//  Bonsai World
//
//  Garden Profile — persisted Garden + Locations in that Garden.
//  Map shows Garden Position + Location pins (Mac Gardens / Locations map).
//

import MapKit
import SwiftUI

struct GardenProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appendMobileRoute) private var appendMobileRoute

    let gardenID: UUID

    @State private var confirmDelete = false
    @State private var isShowingNewLocation = false
    @State private var pendingCreatedLocationID: UUID?
    @State private var isEditingGarden = false

    private var garden: Garden? { library.garden(id: gardenID) }

    /// Mac User Profile: Delete is offered for non-default Gardens when more than one exists.
    private var canDelete: Bool {
        guard let garden else { return false }
        return library.gardens.count > 1 && !garden.isDefault
    }

    var body: some View {
        Group {
            if let garden {
                profileList(garden)
            } else {
                ContentUnavailableView("Garden not found", systemImage: "mappin.and.ellipse")
            }
        }
    }

    private func profileList(_ garden: Garden) -> some View {
        let locationsHere = library.locations(inGarden: garden.id)
        let pins = gardenMapPins(garden: garden, locations: locationsHere)
        return List {
            // Map hero first — same role as tree photos (view-only; Edit places the pin).
            Section {
                GardenProfileMap(pins: pins)
                    .listRowInsets(EdgeInsets(
                        top: FaloSpacing.small,
                        leading: FaloSpacing.medium,
                        bottom: FaloSpacing.small,
                        trailing: FaloSpacing.medium
                    ))
                    .listRowBackground(BonsaiWorldColors.surface)

                Text(
                    pins.contains(where: { $0.kind == .garden })
                        ? "Garden Position and Locations on the map."
                        : "Edit to place Garden Position."
                )
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .listRowBackground(BonsaiWorldColors.surface)

                Button {
                    isEditingGarden = true
                } label: {
                    Text("Edit Map")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .listRowBackground(BonsaiWorldColors.surface)
                .accessibilityLabel("Edit Map")
                .accessibilityHint("Place or move the Garden Position pin")
            }

            Section {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text(garden.name)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if garden.isDefault {
                        Text("Default")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
                    if !locationsHere.isEmpty {
                        Text(pinnedLocationsCaption(locationsHere))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
                }
                .padding(.vertical, FaloSpacing.small)
                .listRowBackground(BonsaiWorldColors.surface)
            }

            if garden.hemisphere != nil || garden.season != nil {
                Section("Climate") {
                    if let hemisphere = garden.hemisphere {
                        LabeledContent("Hemisphere", value: hemisphere.title)
                            .font(FaloTypography.caption)
                            .listRowBackground(BonsaiWorldColors.surface)
                    }
                    if let season = garden.season {
                        LabeledContent("Season", value: season.title)
                            .font(FaloTypography.caption)
                            .listRowBackground(BonsaiWorldColors.surface)
                        Text(season.summary)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }

            if hasAddress(garden) {
                Section("Address") {
                    if !trimmed(garden.address).isEmpty {
                        profileLine(garden.address)
                    }
                    if !trimmed(garden.postalCode).isEmpty || !trimmed(garden.city).isEmpty {
                        profileLine([garden.postalCode, garden.city].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.joined(separator: " "))
                    }
                    if !trimmed(garden.country).isEmpty {
                        profileLine(garden.country)
                    }
                }
            }

            Section("Locations") {
                if locationsHere.isEmpty {
                    Text("Empty")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                    Button("New Location") {
                        isShowingNewLocation = true
                    }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                    .listRowBackground(BonsaiWorldColors.surface)
                    .accessibilityLabel("New Location")
                    .accessibilityHint("Add a location in this garden")
                } else {
                    ForEach(locationsHere) { location in
                        NavigationLink(value: MobileRoute.location(location.id)) {
                            gardenLocationRow(location)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }

            Section("Greenhouses") {
                let greenhousesHere = library.greenhouses(inGarden: garden.id)
                if greenhousesHere.isEmpty {
                    Text("No Greenhouses in this Garden yet.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(greenhousesHere) { greenhouse in
                        NavigationLink(value: MobileRoute.greenhouse(greenhouse.id)) {
                            Text(greenhouse.name)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }

            if canDelete {
                Section {
                    Button("Delete Garden", role: .destructive) {
                        confirmDelete = true
                    }
                    .font(FaloTypography.caption)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                    .listRowBackground(BonsaiWorldColors.surface)
                    .accessibilityLabel("Delete Garden")
                    .accessibilityHint("Remove this garden. Locations stay in the library.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(garden.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    isEditingGarden = true
                }
                .accessibilityLabel("Edit Garden")
            }
        }
        .navigationDestination(isPresented: $isEditingGarden) {
            EditGardenView(gardenID: garden.id)
        }
        .confirmationDialog(
            "Delete this garden?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                library.deleteGarden(id: garden.id)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Locations stay in the library. Assign them to another Garden.")
        }
        .sheet(isPresented: $isShowingNewLocation, onDismiss: {
            if let id = pendingCreatedLocationID {
                pendingCreatedLocationID = nil
                appendMobileRoute(.location(id))
            }
        }) {
            NewLocationView(initialGardenID: garden.id) { id in
                pendingCreatedLocationID = id
            }
        }
    }

    private func pinnedLocationsCaption(_ locations: [Location]) -> String {
        let pinned = locations.filter { $0.geographicPosition != nil }.count
        let total = locations.count
        if pinned == 0 { return total == 1 ? "1 Location" : "\(total) Locations" }
        if pinned == total {
            return pinned == 1 ? "1 Location pinned" : "\(pinned) Locations pinned"
        }
        return "\(pinned) of \(total) pinned"
    }

    private func gardenLocationRow(_ location: Location) -> some View {
        let count = library.trees(at: location.id).count
        let hasPin = location.geographicPosition != nil
        return HStack(alignment: .center, spacing: FaloSpacing.medium) {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text(location.name)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if location.isSystemSeed {
                        Text("Seed")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }
                }
                Text(count == 0 ? "Empty" : (count == 1 ? "1 Tree" : "\(count) Trees"))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
            Spacer(minLength: 0)
            if hasPin {
                Image(systemName: "mappin.circle.fill")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .accessibilityLabel("Has map pin")
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
        .accessibilityElement(children: .combine)
    }

    private func hasAddress(_ garden: Garden) -> Bool {
        !trimmed(garden.address).isEmpty
            || !trimmed(garden.postalCode).isEmpty
            || !trimmed(garden.city).isEmpty
            || !trimmed(garden.country).isEmpty
    }

    private func profileLine(_ text: String) -> some View {
        Text(text)
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .listRowBackground(BonsaiWorldColors.surface)
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func gardenMapPins(garden: Garden, locations: [Location]) -> [GardenProfileMapPin] {
        var pins: [GardenProfileMapPin] = []
        if let latitude = garden.latitude, let longitude = garden.longitude {
            pins.append(GardenProfileMapPin(
                id: garden.id,
                title: garden.name,
                latitude: latitude,
                longitude: longitude,
                kind: .garden
            ))
        }
        for location in locations {
            guard let position = location.geographicPosition else { continue }
            pins.append(GardenProfileMapPin(
                id: location.id,
                title: location.name,
                latitude: position.latitude,
                longitude: position.longitude,
                kind: .location
            ))
        }
        return pins
    }
}

private struct GardenProfileMapPin: Identifiable {
    enum Kind {
        case garden
        case location
    }

    let id: UUID
    let title: String
    let latitude: Double
    let longitude: Double
    let kind: Kind

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

private struct GardenProfileMap: View {
    let pins: [GardenProfileMapPin]

    var body: some View {
        Map(initialPosition: .region(region)) {
            ForEach(pins) { pin in
                Marker(
                    pin.title,
                    systemImage: pin.kind == .garden ? "house.fill" : "mappin.circle.fill",
                    coordinate: pin.coordinate
                )
                .tint(pin.kind == .garden ? BonsaiWorldColors.statusAttention : BonsaiWorldColors.accent)
            }
        }
        .mapStyle(.standard)
        .frame(height: 260)
        .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityLabel(
            pins.isEmpty
                ? "Garden map with no pins yet"
                : "Garden map with \(pins.count) pins"
        )
    }

    private var region: MKCoordinateRegion {
        guard let first = pins.first else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 62, longitude: 10),
                span: MKCoordinateSpan(latitudeDelta: 8, longitudeDelta: 8)
            )
        }
        guard pins.count > 1 else {
            return MKCoordinateRegion(
                center: first.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
            )
        }
        let lats = pins.map(\.latitude)
        let lons = pins.map(\.longitude)
        let minLat = lats.min() ?? first.latitude
        let maxLat = lats.max() ?? first.latitude
        let minLon = lons.min() ?? first.longitude
        let maxLon = lons.max() ?? first.longitude
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )
        let latDelta = max(0.02, (maxLat - minLat) * 1.6)
        let lonDelta = max(0.02, (maxLon - minLon) * 1.6)
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)
        )
    }
}

#Preview {
    NavigationStack {
        GardenProfileView(gardenID: CanonicalLocationID.defaultGardenID)
    }
    .environment(DemoLibrary.preview)
}
