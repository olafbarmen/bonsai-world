//
//  MobileSoilMixesSettingsView.swift
//  Bonsai World
//
//  Settings → Reference Data → Soil Mixes (Mac path).
//

import SwiftUI

struct MobileSoilMixesSettingsView: View {
    var body: some View {
        SoilMixListView(title: "Soil Mixes")
            .navigationDestination(for: MobileRoute.self) { route in
                if case .soilMix(let mixID) = route {
                    SoilMixProfileView(mixID: mixID)
                }
            }
    }
}

#Preview {
    NavigationStack {
        MobileSoilMixesSettingsView()
    }
    .environment(DemoLibrary.preview)
}
