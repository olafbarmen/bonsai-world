//
//  SeedBatchTreatmentPhase+Labels.swift
//  Bonsai World
//
//  Display helpers for treatment phases (Mac parity).
//

import Foundation

extension SeedBatchTreatmentPhase {
    var recommendedDurationLabel: String? {
        SpeciesStratificationProfile.durationRangeLabel(
            minDays: recommendedDurationMinDays,
            maxDays: recommendedDurationMaxDays
        )
    }

    var temperatureLabel: String? {
        SpeciesStratificationProfile.temperatureRangeLabel(
            min: recommendedTemperatureMin,
            max: recommendedTemperatureMax
        )
    }
}
