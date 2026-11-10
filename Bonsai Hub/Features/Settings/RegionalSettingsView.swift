//
//  RegionalSettingsView.swift
//  Bonsai World
//
//  Settings → Regional Settings — display preferences only (no addresses).
//

import SwiftUI

struct RegionalSettingsView: View {
    @Environment(AppSettings.self) private var appSettings

    var body: some View {
        @Bindable var appSettings = appSettings

        Form {
            Section {
                Picker("Currency", selection: $appSettings.currency) {
                    ForEach(AppCurrency.allCases) { currency in
                        Text(currency.menuTitle).tag(currency)
                    }
                }
            } header: {
                Text("Currency")
            } footer: {
                Text("Changing currency updates how prices are shown. It does not convert amounts.")
            }

            Section {
                Picker("Measurement System", selection: $appSettings.measurementSystem) {
                    ForEach(MeasurementSystem.allCases) { system in
                        Text(system.menuTitle).tag(system)
                    }
                }
                Picker("Temperature Unit", selection: $appSettings.temperatureUnit) {
                    ForEach(TemperatureUnit.allCases) { unit in
                        Text(unit.menuTitle).tag(unit)
                    }
                }
            } header: {
                Text("Units")
            } footer: {
                Text("Measurement values are stored in millimetres. Temperature is for Weather display.")
            }

            // Date / Time / First Day of Week deferred —
            // Documentation/Project/DeferredSettingsFeatures.md
        }
        .formStyle(.grouped)
        .faloScrollSurface()
        .bonsaiWorkspaceNavigationTitle("Regional Settings")
    }
}

#Preview {
    RegionalSettingsView()
        .environment(AppSettings())
}
