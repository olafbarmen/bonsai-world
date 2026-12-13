//
//  TelldusAddOnCard.swift
//  Bonsai World
//
//  Other APIs → Telldus Live keys + sensor list (Dashboard requires Location).
//

import SwiftUI

struct TelldusAddOnCard: View {
    var locations: [(id: UUID, name: String)]
    var onRemoved: () -> Void

    @Environment(TelldusService.self) private var telldusService

    @State private var publicKey = ""
    @State private var privateKey = ""
    @State private var token = ""
    @State private var tokenSecret = ""
    @State private var isRevealed = false
    @State private var pendingLocationSensorID: String?
    @State private var selectionTick = UUID()

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("Telldus Live")
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            Text("Keys stay on this device. Check a sensor and pick a Location — only then it appears on Dashboard.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            credentialFields

            HStack {
                Button("Refresh sensors") {
                    Task { await telldusService.refreshIfNeeded(force: true) }
                }
                #if os(macOS)
                .buttonStyle(.borderless)
                #endif
                .disabled(!TelldusAPIConfiguration.hasUsableCredentials)

                Spacer(minLength: 0)

                Button("Remove add-on", role: .destructive) {
                    TelldusAPIConfiguration.removeAddOn()
                    onRemoved()
                }
                #if os(macOS)
                .buttonStyle(.borderless)
                #endif
            }
            .font(FaloTypography.caption)

            sensorList
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .onAppear {
            loadCredentialsIntoFields()
            Task { await telldusService.refreshIfNeeded(force: true) }
        }
        .sheet(isPresented: Binding(
            get: { pendingLocationSensorID != nil },
            set: { if !$0 { pendingLocationSensorID = nil } }
        )) {
            locationPickerSheet
        }
    }

    /// Scrollable list — confirmationDialog on Mac only shows the first few Locations.
    private var locationPickerSheet: some View {
        NavigationStack {
            List {
                if locations.isEmpty {
                    Text("No Locations yet. Add one under Garden → Locations (or My World → Reference Data).")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    Section {
                        ForEach(locations, id: \.id) { location in
                            Button {
                                if let id = pendingLocationSensorID {
                                    TelldusAPIConfiguration.setSensorOnDashboard(
                                        id: id,
                                        locationID: location.id
                                    )
                                    selectionTick = UUID()
                                }
                                pendingLocationSensorID = nil
                            } label: {
                                Text(location.name)
                                    .font(FaloTypography.body)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            #if os(iOS)
                            .listRowBackground(BonsaiWorldColors.surface)
                            #endif
                        }
                    } footer: {
                        Text("A Location is required before the sensor shows on Dashboard.")
                            .font(FaloTypography.caption)
                    }
                }
            }
            #if os(iOS)
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            #endif
            .navigationTitle("Choose Location")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { pendingLocationSensorID = nil }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 320, minHeight: 420)
        #endif
        .preferredColorScheme(.light)
    }

    private var credentialFields: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(TelldusAPIConfiguration.hasUsableCredentials ? "Keys: saved" : "Keys: incomplete")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            keyField("Public key", text: $publicKey)
            keyField("Private key", text: $privateKey)
            keyField("Token", text: $token)
            keyField("Token secret", text: $tokenSecret)

            #if os(macOS)
            Button(isRevealed ? "Hide keys" : "Show keys") {
                isRevealed.toggle()
            }
            .buttonStyle(.borderless)
            .font(FaloTypography.caption)
            #else
            Toggle("Show keys", isOn: $isRevealed)
                .font(FaloTypography.caption)
            #endif

            Button("Clear keys") {
                publicKey = ""
                privateKey = ""
                token = ""
                tokenSecret = ""
                TelldusAPIConfiguration.setCredentials(nil)
            }
            .font(FaloTypography.caption)
            #if os(macOS)
            .buttonStyle(.borderless)
            #endif
            .disabled(!TelldusAPIConfiguration.hasUsableCredentials
                      && publicKey.isEmpty && privateKey.isEmpty && token.isEmpty && tokenSecret.isEmpty)
        }
    }

    private func keyField(_ title: String, text: Binding<String>) -> some View {
        Group {
            if isRevealed {
                TextField(title, text: text)
            } else {
                SecureField(title, text: text)
            }
        }
        #if os(macOS)
        .textFieldStyle(.roundedBorder)
        #endif
        .onChange(of: text.wrappedValue) { _, _ in
            persistCredentialsFromFields()
        }
    }

    @ViewBuilder
    private var sensorList: some View {
        switch telldusService.state {
        case .idle:
            EmptyView()
        case .loading:
            Text("Loading sensors…")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        case .failed(let message):
            Text(message)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.statusAttention)
        case .loaded:
            if let sensors = telldusService.snapshot?.sensors, !sensors.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text("Sensors")
                        .font(FaloTypography.cardRowTitle)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    ForEach(sensors) { sensor in
                        sensorRow(sensor)
                    }
                }
            } else {
                Text("No sensors returned from Telldus.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
    }

    private func sensorRow(_ sensor: TelldusSensorReading) -> some View {
        let _ = selectionTick
        let onDash = TelldusAPIConfiguration.isOnDashboard(sensor.id)
        let locationID = TelldusAPIConfiguration.locationID(forSensorID: sensor.id)
        let locationName = locationID.flatMap { id in locations.first { $0.id == id }?.name }

        return VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: Binding(
                get: { onDash },
                set: { enabled in
                    if enabled {
                        if locations.isEmpty {
                            return
                        }
                        if let existing = locationID {
                            TelldusAPIConfiguration.setSensorOnDashboard(id: sensor.id, locationID: existing)
                            selectionTick = UUID()
                        } else {
                            pendingLocationSensorID = sensor.id
                        }
                    } else {
                        TelldusAPIConfiguration.setSensorOnDashboard(id: sensor.id, locationID: nil)
                        selectionTick = UUID()
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sensor.name)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(sensorMetricsLine(sensor))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
            #if os(macOS)
            .toggleStyle(.checkbox)
            #endif

            if onDash {
                HStack {
                    Text(locationName.map { "Location: \($0)" } ?? "Location required")
                        .font(FaloTypography.caption)
                        .foregroundStyle(locationName == nil
                                         ? BonsaiWorldColors.statusAttention
                                         : BonsaiWorldColors.textSecondary)
                    Spacer(minLength: 0)
                    Button("Change Location") {
                        pendingLocationSensorID = sensor.id
                    }
                    .font(FaloTypography.caption)
                    #if os(macOS)
                    .buttonStyle(.borderless)
                    #endif
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func sensorMetricsLine(_ sensor: TelldusSensorReading) -> String {
        var parts: [String] = []
        if let temperature = sensor.temperature { parts.append(temperature) }
        if let humidity = sensor.humidity { parts.append(humidity) }
        if let rain = sensor.rain { parts.append("Rain \(rain)") }
        if let wind = sensor.wind { parts.append("Wind \(wind)") }
        if parts.isEmpty { return sensor.detail }
        return parts.joined(separator: " · ")
    }

    private func loadCredentialsIntoFields() {
        let creds = TelldusAPIConfiguration.credentials()
        publicKey = creds?.publicKey ?? ""
        privateKey = creds?.privateKey ?? ""
        token = creds?.token ?? ""
        tokenSecret = creds?.tokenSecret ?? ""
    }

    private func persistCredentialsFromFields() {
        let creds = TelldusCredentials(
            publicKey: publicKey,
            privateKey: privateKey,
            token: token,
            tokenSecret: tokenSecret
        )
        if creds.publicKey.isEmpty && creds.privateKey.isEmpty && creds.token.isEmpty && creds.tokenSecret.isEmpty {
            TelldusAPIConfiguration.setCredentials(nil)
        } else {
            TelldusAPIConfiguration.setCredentials(creds)
        }
    }
}
