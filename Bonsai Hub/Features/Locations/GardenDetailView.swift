//
//  GardenDetailView.swift
//  Bonsai World
//
//  Garden → Gardens detail — map hero first (view-only), then address and Locations.
//  Edit opens GardenEditorSheet / Garden Position placement (F1).
//

import SwiftUI

struct GardenDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(UserProfileStore.self) private var profile
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(GreenhouseService.self) private var greenhouseService

    @State private var editorGarden: Garden?
    @State private var mapStyle: LocationMapStyle = .standard
    @State private var camera: LocationMapCamera = .defaultGarden
    @State private var focusRequest: LocationMapFocusRequest?
    @State private var framedGardenID: UUID?

    private var garden: Garden? {
        _ = profile.revision
        guard let id = appState.selectedGardenID else { return nil }
        return profile.garden(id: id)
    }

    private var locationsHere: [LocationReference] {
        guard let garden else { return [] }
        _ = referenceData.locations
        return referenceData.locations
            .filter { $0.gardenID == garden.id }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private var greenhousesHere: [Greenhouse] {
        guard let garden else { return [] }
        return greenhouseService.greenhouses(inGarden: garden.id)
    }

    var body: some View {
        Group {
            if let garden {
                gardenDetail(garden)
            } else {
                ContentUnavailableView(
                    "Select a Garden",
                    systemImage: "building.2",
                    description: Text("Choose a Garden in the list to see its map, address, and Locations.")
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .sheet(item: $editorGarden) { draft in
            GardenEditorSheet(garden: draft)
        }
    }

    @ViewBuilder
    private func gardenDetail(_ garden: Garden) -> some View {
        VStack(spacing: 0) {
            mapHero(garden)
                .frame(minHeight: 240)
                .frame(maxHeight: .infinity)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: FaloSpacing.large) {
                    DetailHeader(
                        title: garden.name,
                        subtitle: garden.isDefault ? "Default Garden" : nil,
                        onEdit: { editorGarden = garden }
                    )

                    if hasAddress(garden) || garden.climateSummary != nil {
                        DetailCard(title: "Overview") {
                            if hasAddress(garden) {
                                labeledLine("Address", garden.composedAddress)
                            }
                            if let climate = garden.climateSummary {
                                labeledLine("Climate", climate)
                            }
                            labeledLine(
                                "Locations",
                                locationsHere.isEmpty
                                    ? "Empty"
                                    : (locationsHere.count == 1
                                        ? "1 Location"
                                        : "\(locationsHere.count) Locations")
                            )
                            if garden.gardenPosition == nil {
                                Text("Edit to place Garden Position on the map.")
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        DetailCard(title: "Overview") {
                            labeledLine(
                                "Locations",
                                locationsHere.isEmpty
                                    ? "Empty"
                                    : (locationsHere.count == 1
                                        ? "1 Location"
                                        : "\(locationsHere.count) Locations")
                            )
                            Text(
                                garden.gardenPosition == nil
                                    ? "Edit to place Garden Position on the map."
                                    : "Garden Position is set."
                            )
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                        }
                    }

                    DetailCard(title: locationsHeading) {
                        if locationsHere.isEmpty {
                            Text("No Locations in this Garden yet.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(locationsHere) { location in
                                Button {
                                    appState.selectedLocationID = location.id
                                    appState.selectSection(.locationsPlaces)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(location.name)
                                                .font(FaloCardTypography.fieldValue)
                                            Text(location.geographicPosition == nil ? "No pin" : "Pinned")
                                                .font(FaloTypography.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "chevron.right")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(.tertiary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, FaloSpacing.xSmall)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    DetailCard(title: "Greenhouses") {
                        if greenhousesHere.isEmpty {
                            Text("No Greenhouses in this Garden yet.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(greenhousesHere) { greenhouse in
                                Button {
                                    appState.selectedGreenhouseID = greenhouse.id
                                    appState.selectSection(.locationsGreenhouses)
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(greenhouse.name)
                                                .font(FaloCardTypography.fieldValue)
                                            Text(greenhouse.form.title)
                                                .font(FaloTypography.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                        Image(systemName: "chevron.right")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(.tertiary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, FaloSpacing.xSmall)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(FaloSpacing.xLarge)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .faloScrollSurface()
            .frame(minHeight: 180)
            .frame(maxHeight: .infinity)
        }
        .onAppear { frameMap(for: garden) }
        .onChange(of: garden.id) { _, _ in
            framedGardenID = nil
            frameMap(for: garden)
        }
        .onChange(of: profile.revision) { _, _ in
            if let garden = self.garden {
                framedGardenID = nil
                frameMap(for: garden)
            }
        }
    }

    private var locationsHeading: String {
        let count = locationsHere.count
        if count == 0 { return "Locations" }
        return count == 1 ? "1 Location" : "\(count) Locations"
    }

    @ViewBuilder
    private func mapHero(_ garden: Garden) -> some View {
        ZStack(alignment: .bottomTrailing) {
            LocationMapView(
                annotations: mapAnnotations(for: garden),
                mapStyle: $mapStyle,
                camera: $camera,
                focusRequest: focusRequest,
                selectedAnnotationID: garden.id,
                allowsMapClickPlacement: false
            )

            Button("Edit Map") {
                editorGarden = garden
            }
            .buttonStyle(.borderedProminent)
            .padding(FaloSpacing.medium)
            .help("Place or change Garden Position")
        }
    }

    private func mapAnnotations(for garden: Garden) -> [LocationMapAnnotation] {
        var pins: [LocationMapAnnotation] = []
        if let coordinate = garden.gardenPosition {
            pins.append(
                LocationMapAnnotation(
                    id: garden.id,
                    title: garden.name,
                    subtitle: garden.isDefault ? "Default Garden" : "Garden",
                    coordinate: coordinate,
                    level: .garden,
                    isHighlighted: true
                )
            )
        }
        for location in locationsHere {
            guard let coordinate = location.geographicPosition?.coordinate else { continue }
            pins.append(
                LocationMapAnnotation(
                    id: location.id,
                    title: location.name,
                    subtitle: "Location",
                    coordinate: coordinate,
                    level: .location
                )
            )
        }
        return pins
    }

    private func frameMap(for garden: Garden) {
        guard framedGardenID != garden.id else { return }
        framedGardenID = garden.id
        let pins = mapAnnotations(for: garden)
        if let gardenPosition = garden.gardenPosition {
            let focus = LocationMapCamera(center: gardenPosition, visibleMeters: 1_200)
            camera = focus
            focusRequest = LocationMapFocusRequest(camera: focus)
            return
        }
        if let first = pins.first {
            let focus = LocationMapCamera(center: first.coordinate, visibleMeters: 2_400)
            camera = focus
            focusRequest = LocationMapFocusRequest(camera: focus)
            return
        }
        camera = .defaultGarden
        focusRequest = LocationMapFocusRequest(camera: .defaultGarden)
    }

    private func hasAddress(_ garden: Garden) -> Bool {
        !garden.composedAddress.isEmpty
    }

    @ViewBuilder
    private func labeledLine(_ label: String, _ value: String) -> some View {
        LabeledContent(label) {
            Text(value)
                .foregroundStyle(.primary)
                .textSelection(.enabled)
        }
        .font(FaloTypography.caption)
    }
}
