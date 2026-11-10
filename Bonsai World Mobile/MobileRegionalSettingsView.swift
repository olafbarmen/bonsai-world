//
//  MobileRegionalSettingsView.swift
//  Bonsai World
//
//  Settings → Regional Settings — Mac parity (currency, units, calendar).
//

import SwiftUI

struct MobileRegionalSettingsView: View {
    @Bindable private var prefs = MobileRegionalPreferences.shared

    var body: some View {
        Form {
            Section {
                Picker("Currency", selection: $prefs.currency) {
                    ForEach(MobileAppCurrency.allCases) { currency in
                        Text(currency.menuTitle).tag(currency)
                    }
                }
            } header: {
                Text("Currency")
            } footer: {
                Text("Changing currency updates how prices are shown. It does not convert amounts.")
                    .font(FaloTypography.caption)
            }

            Section {
                Picker("Measurement System", selection: $prefs.measurementSystem) {
                    ForEach(MobileMeasurementSystem.allCases) { system in
                        Text(system.menuTitle).tag(system)
                    }
                }
                Picker("Temperature Unit", selection: $prefs.temperatureUnit) {
                    ForEach(TemperatureUnit.allCases) { unit in
                        Text(unit.menuTitle).tag(unit)
                    }
                }
            } header: {
                Text("Units")
            } footer: {
                Text("Measurement values are stored in millimetres. Temperature is for Weather display.")
                    .font(FaloTypography.caption)
            }

            // Date / Time / First Day of Week deferred —
            // Documentation/Project/DeferredSettingsFeatures.md
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Regional Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}
