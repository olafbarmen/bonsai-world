//
//  RainPointAddOnCard.swift
//  Bonsai World
//
//  Other APIs → RainPoint Home — email / password. Dashboard requires Location.
//

import SwiftUI

struct RainPointAddOnCard: View {
    var locations: [(id: UUID, name: String)]
    var onRemoved: () -> Void

    @Environment(RainPointService.self) private var rainPointService

    @State private var email = ""
    @State private var password = ""
    @State private var countryCode = "47"
    @State private var isRevealed = false
    @State private var pendingLocationSensorID: String?
    @State private var selectionTick = UUID()

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("RainPoint Home")
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            Text("Same email and password as RainPoint Home. Stored on this device. Check a sensor and pick a Location — only then it appears on Dashboard. RainPoint allows one cloud session per account, so this login can sign out the RainPoint app (and the other Bonsai World device if both use the same RainPoint account). Invite a second RainPoint account as a home member if you want the phone app to stay signed in.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            credentialFields

            HStack {
                Button("Refresh sensors") {
                    Task { await rainPointService.refreshIfNeeded(force: true) }
                }
                #if os(macOS)
                .buttonStyle(.borderless)
                #endif
                .disabled(!RainPointAPIConfiguration.hasUsableCredentials)

                Spacer(minLength: 0)

                Button("Remove add-on", role: .destructive) {
                    RainPointAPIConfiguration.removeAddOn()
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
            if let credentials = RainPointAPIConfiguration.credentials() {
                email = credentials.email
                password = credentials.password
                countryCode = credentials.countryCode.isEmpty ? "47" : credentials.countryCode
            }
            Task { await rainPointService.refreshIfNeeded(force: true) }
        }
        .sheet(isPresented: Binding(
            get: { pendingLocationSensorID != nil },
            set: { if !$0 { pendingLocationSensorID = nil } }
        )) {
            locationPickerSheet
        }
    }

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
                                    RainPointAPIConfiguration.setSensorOnDashboard(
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
            Text(RainPointAPIConfiguration.hasUsableCredentials ? "Keys: saved" : "Keys: incomplete")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            keyField("Email", text: $email)
            keyField("Password", text: $password)
            TextField("Country code", text: $countryCode)
                #if os(macOS)
                .textFieldStyle(.roundedBorder)
                #endif
                .onChange(of: countryCode) { _, _ in
                    persistCredentials()
                }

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
                email = ""
                password = ""
                countryCode = "47"
                RainPointAPIConfiguration.setCredentials(nil)
                RainPointAPIConfiguration.setSession(nil)
            }
            .font(FaloTypography.caption)
            #if os(macOS)
            .buttonStyle(.borderless)
            #endif
            .disabled(!RainPointAPIConfiguration.hasUsableCredentials
                      && email.isEmpty && password.isEmpty)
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
            persistCredentials()
        }
    }

    private func persistCredentials() {
        RainPointAPIConfiguration.setCredentials(
            RainPointCredentials(
                email: email,
                password: password,
                countryCode: countryCode
            )
        )
    }

    @ViewBuilder
    private var sensorList: some View {
        switch rainPointService.state {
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
            if let sensors = rainPointService.snapshot?.sensors, !sensors.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text("Sensors")
                        .font(FaloTypography.cardRowTitle)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    ForEach(sensors) { sensor in
                        sensorRow(sensor)
                    }
                }
            } else {
                Text("No sensors returned from RainPoint Home.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        }
    }

    private func sensorRow(_ sensor: TelldusSensorReading) -> some View {
        let _ = selectionTick
        let onDash = RainPointAPIConfiguration.isOnDashboard(sensor.id)
        let locationID = RainPointAPIConfiguration.locationID(forSensorID: sensor.id)
        let locationName = locationID.flatMap { id in locations.first { $0.id == id }?.name }

        return VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: Binding(
                get: { onDash },
                set: { enabled in
                    if enabled {
                        if locations.isEmpty { return }
                        if let existing = locationID {
                            RainPointAPIConfiguration.setSensorOnDashboard(id: sensor.id, locationID: existing)
                            selectionTick = UUID()
                        } else {
                            pendingLocationSensorID = sensor.id
                        }
                    } else {
                        RainPointAPIConfiguration.setSensorOnDashboard(id: sensor.id, locationID: nil)
                        selectionTick = UUID()
                    }
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sensor.name)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(metricsLine(sensor))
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

    private func metricsLine(_ sensor: TelldusSensorReading) -> String {
        var parts: [String] = []
        if let temperature = sensor.temperature { parts.append(temperature) }
        if let humidity = sensor.humidity { parts.append(humidity) }
        if let rain = sensor.rain { parts.append("Rain \(rain)") }
        if parts.isEmpty { return sensor.detail.isEmpty ? "No reading yet" : sensor.detail }
        return parts.joined(separator: " · ")
    }
}
