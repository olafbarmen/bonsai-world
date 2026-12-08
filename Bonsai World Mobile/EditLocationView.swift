//
//  EditLocationView.swift
//  Bonsai World
//
//  Field Location edit — Name, Garden, Location Type, map pin, Description, Notes.
//  Save / Cancel. No nested NavigationStack.
//

import SwiftUI

struct EditLocationView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let locationID: UUID

    @State private var name = ""
    @State private var gardenID = CanonicalLocationID.defaultGardenID
    @State private var locationTypeID = CanonicalLocationID.defaultLocationTypeID
    @State private var descriptionText = ""
    @State private var notes = ""
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var environmentSetting: LocationEnvironmentSetting?
    @State private var shadeLevel: LocationShadeLevel?
    @State private var windExposure: LocationWindExposure?
    @State private var rainExposure: LocationRainExposure?
    @State private var humidity: LocationHumidityLevel?
    @State private var airFlow: LocationAirFlow?
    @State private var winterProtection: LocationWinterProtection?
    @State private var didLoadDraft = false

    private var location: Location? { library.location(id: locationID) }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Group {
            if location != nil {
                editorForm
            } else {
                ContentUnavailableView("Location not found", systemImage: "mappin.and.ellipse")
            }
        }
    }

    private var editorForm: some View {
        Form {
            Section {
                TextField("Name", text: $name)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Name")

                Picker("Garden", selection: $gardenID) {
                    ForEach(gardenOptions) { item in
                        Text(item.name).tag(item.id)
                    }
                }
                .accessibilityLabel("Garden")

                Picker("Location Type", selection: $locationTypeID) {
                    ForEach(locationTypeOptions) { item in
                        Text(item.name).tag(item.id)
                    }
                }
                .accessibilityLabel("Location Type")

                TextField("Description", text: $descriptionText, axis: .vertical)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(2...5)
                    .accessibilityLabel("Description")

                TextField("Notes", text: $notes, axis: .vertical)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(2...6)
                    .accessibilityLabel("Notes")
            } header: {
                Text("General")
            } footer: {
                Text("Name, Garden, and Location Type are required.")
                    .font(FaloTypography.caption)
            }

            Section {
                environmentPicker("Setting", selection: $environmentSetting)
                environmentPicker("Shade Level", selection: $shadeLevel)
                environmentPicker("Wind Exposure", selection: $windExposure)
                environmentPicker("Rain Exposure", selection: $rainExposure)
                environmentPicker("Humidity", selection: $humidity)
                environmentPicker("Air Flow", selection: $airFlow)
                environmentPicker("Winter Protection", selection: $winterProtection)
            } header: {
                Text("Environment")
            } footer: {
                Text("Greenhouse, Cold Greenhouse, and Polytunnel appear on Care → Spring Care for the heat / vent check.")
                    .font(FaloTypography.caption)
            }

            Section("Map") {
                MobileYamadoriMapCard(
                    latitude: $latitude,
                    longitude: $longitude,
                    primaryTitle: name.isEmpty ? "Location" : name
                )
                .listRowInsets(EdgeInsets(
                    top: FaloSpacing.small,
                    leading: FaloSpacing.medium,
                    bottom: FaloSpacing.small,
                    trailing: FaloSpacing.medium
                ))
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Edit Location")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
            }
        }
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .saveWhenLibraryCloses { commit() }
        .onAppear {
            guard !didLoadDraft, let location else { return }
            name = location.name
            gardenID = location.gardenID
            locationTypeID = location.locationTypeID
            descriptionText = location.locationDescription
            notes = location.notes
            latitude = location.latitude
            longitude = location.longitude
            environmentSetting = location.environment.setting
            shadeLevel = location.environment.shadeLevel
            windExposure = location.environment.windExposure
            rainExposure = location.environment.rainExposure
            humidity = location.environment.humidity
            airFlow = location.environment.airFlow
            winterProtection = location.environment.winterProtection
            didLoadDraft = true
        }
    }

    private var gardenOptions: [CanonicalLocationID.Item] {
        pickerOptions(library.orderedGardens.map {
            CanonicalLocationID.Item(id: $0.id, name: $0.name)
        }, selected: gardenID, name: { library.gardenName(for: $0) })
    }

    private var locationTypeOptions: [CanonicalLocationID.Item] {
        pickerOptions(
            CanonicalLocationID.locationTypeCatalog,
            selected: locationTypeID,
            name: CanonicalLocationID.locationTypeName
        )
    }

    private var editedEnvironment: LocationEnvironmentProfile {
        var environment = location?.environment ?? .unset
        environment.setting = environmentSetting
        environment.shadeLevel = shadeLevel
        environment.windExposure = windExposure
        environment.rainExposure = rainExposure
        environment.humidity = humidity
        environment.airFlow = airFlow
        environment.winterProtection = winterProtection
        return environment
    }

    private func environmentPicker<Option: Identifiable & Hashable>(
        _ label: String,
        selection: Binding<Option?>
    ) -> some View where Option.ID == Option, Option: CaseIterable, Option.AllCases: RandomAccessCollection {
        Picker(label, selection: selection) {
            Text("Not Set").tag(Optional<Option>.none)
            ForEach(Array(Option.allCases)) { option in
                Text(optionTitle(option)).tag(Optional(option))
            }
        }
        .accessibilityLabel(label)
    }

    private func optionTitle<Option>(_ option: Option) -> String {
        switch option {
        case let value as LocationEnvironmentSetting: value.title
        case let value as LocationShadeLevel: value.title
        case let value as LocationWindExposure: value.title
        case let value as LocationRainExposure: value.title
        case let value as LocationHumidityLevel: value.title
        case let value as LocationAirFlow: value.title
        case let value as LocationWinterProtection: value.title
        default: ""
        }
    }

    private func save() {
        commit()
        dismiss()
    }

    /// Writes the open location without leaving the screen, so a later Save does not add a second one.
    private func commit() {
        let position: GeographicPosition? = {
            guard let latitude, let longitude else { return nil }
            return GeographicPosition(latitude: latitude, longitude: longitude)
        }()
        library.updateLocation(
            id: locationID,
            name: name,
            description: descriptionText,
            notes: notes,
            gardenID: gardenID,
            locationTypeID: locationTypeID,
            geographicPosition: position,
            environment: editedEnvironment
        )
    }
}

#Preview {
    NavigationStack {
        EditLocationView(locationID: CanonicalLocationID.altan)
    }
    .environment(DemoLibrary.preview)
}
