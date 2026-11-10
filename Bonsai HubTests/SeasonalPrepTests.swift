//
//  SeasonalPrepTests.swift
//  Bonsai HubTests
//

import Testing
import Foundation
@testable import Bonsai_Hub
import BonsaiCore

struct SeasonalPrepTests {
    @Test func southernHemisphereShiftsFebruaryToAugust() {
        let month = CareCalendarKnowledge.localMonth(
            temperateMonth: 2,
            hemisphere: .southern,
            season: .temperate
        )
        #expect(month == 8)
    }

    @Test func coldSeasonMovesAprilFertilizerLater() {
        let temperate = CareCalendarKnowledge.localMonth(
            temperateMonth: 4,
            hemisphere: .northern,
            season: .temperate
        )
        let cold = CareCalendarKnowledge.localMonth(
            temperateMonth: 4,
            hemisphere: .northern,
            season: .cold
        )
        #expect(temperate == 4)
        #expect(cold == 5)
    }

    @Test func mildSeasonMovesFebruarySoilCheckEarlier() {
        let mild = CareCalendarKnowledge.localMonth(
            temperateMonth: 2,
            hemisphere: .northern,
            season: .mild
        )
        #expect(mild == 1)
    }
}
