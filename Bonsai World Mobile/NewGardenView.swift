//
//  NewGardenView.swift
//  Bonsai World
//
//  Field New Garden — Name, Default, Address, Map pin, Climate.
//  Works fully offline on iPhone-only (no Mac / sync required).
//

import SwiftUI

struct NewGardenView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: (UUID) -> Void

    @State private var name = ""
    @State private var isDefault = false
    @State private var address = ""
    @State private var postalCode = ""
    @State private var city = ""
    @State private var country = ""
    @State private var latitude: Double?
    @State private var longitude: Double?
    @State private var hemisphere: GardenHemisphere?
    @State private var season: GardenSeason?
    @State private var hemisphereFollowsPosition = true

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("General") {
                    TextField("Garden Name", text: $name)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Garden Name")

                    Toggle("Default Garden", isOn: $isDefault)
                        .font(FaloTypography.caption)
                        .accessibilityLabel("Default Garden")
                }

                Section("Address") {
                    TextField("Address", text: $address)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Address")
                    TextField("Postal Code", text: $postalCode)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Postal Code")
                    TextField("City", text: $city)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("City")
                    TextField("Country", text: $country)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityLabel("Country")
                }

                Section("Map") {
                    MobileYamadoriMapCard(
                        latitude: $latitude,
                        longitude: $longitude,
                        primaryTitle: name.isEmpty ? "Garden" : name
                    )
                    .listRowInsets(EdgeInsets(
                        top: FaloSpacing.small,
                        leading: FaloSpacing.medium,
                        bottom: FaloSpacing.small,
                        trailing: FaloSpacing.medium
                    ))
                }

                Section {
                    Picker("Hemisphere", selection: $hemisphere) {
                        Text("Not Set").tag(GardenHemisphere?.none)
                        ForEach(GardenHemisphere.allCases) { item in
                            Text(item.title).tag(Optional(item))
                        }
                    }
                    .font(FaloTypography.caption)
                    .accessibilityLabel("Hemisphere")
                    .onChange(of: hemisphere) { _, newValue in
                        guard hemisphereFollowsPosition else { return }
                        let suggested = latitude.map { GardenHemisphere.suggested(latitude: $0) }
                        if newValue != suggested {
                            hemisphereFollowsPosition = false
                        }
                    }

                    Picker("Season", selection: $season) {
                        Text("Not Set").tag(GardenSeason?.none)
                        ForEach(GardenSeason.allCases) { item in
                            Text(item.title).tag(Optional(item))
                        }
                    }
                    .font(FaloTypography.caption)
                    .accessibilityLabel("Season")
                } header: {
                    Text("Climate")
                } footer: {
                    Text(GardenClimate.settingsFooter(
                        hemisphereFollowsPosition: hemisphereFollowsPosition,
                        season: season
                    ))
                    .font(FaloTypography.caption)
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Garden")
            .navigationBarTitleDisplayMode(.inline)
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
            .onChange(of: latitude) { _, newValue in
                guard hemisphereFollowsPosition, let newValue else { return }
                hemisphere = GardenHemisphere.suggested(latitude: newValue)
            }
        }
    }

    private func save() {
        guard let garden = library.addGarden(
            name: name,
            isDefault: isDefault,
            address: address,
            postalCode: postalCode,
            city: city,
            country: country,
            hemisphere: hemisphere,
            season: season,
            latitude: latitude,
            longitude: longitude
        ) else { return }
        onCreated(garden.id)
        dismiss()
    }
}

#Preview {
    NewGardenView(onCreated: { _ in })
        .environment(DemoLibrary.preview)
}
