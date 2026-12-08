//
//  CareWorkspaceView.swift
//  Bonsai World
//
//  Care module shell (BV1) — one sidebar destination; page picker on-page.
//

import SwiftUI

struct CareWorkspaceView: View {
    @Environment(AppState.self) private var appState

    private var page: CarePage { appState.carePage }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            carePagePicker
            Group {
                switch page {
                case .watering: CareWateringView()
                case .fertilizing: CareFertilizingView()
                case .placement: CarePlacementView()
                case .winter: CareWinterView()
                case .spring: CareSpringView()
                case .repotting: CareRepottingView()
                case .health: CareHealthView()
                case .seasonal: CareSeasonalView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle(
            "Care",
            helpMessage: "Care pages for watering, fertilizing, placement, winter, spring, repotting, health, and seasonal work. Each page also has Help for that page’s buttons and lists."
        )
    }

    private var carePagePicker: some View {
        @Bindable var appState = appState
        return HStack(spacing: FaloSpacing.medium) {
            Menu {
                ForEach(CarePage.allCases) { value in
                    Button {
                        appState.carePage = value
                    } label: {
                        if appState.carePage == value {
                            Label(value.title, systemImage: "checkmark")
                        } else {
                            Text(value.title)
                        }
                    }
                }
            } label: {
                HStack(spacing: FaloSpacing.xSmall) {
                    Text(appState.carePage.title)
                        .font(FaloTypography.body.weight(.semibold))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .menuStyle(.borderlessButton)
            .accessibilityLabel("Care page")
            .accessibilityValue(appState.carePage.title)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, FaloSpacing.xLarge)
        .padding(.top, FaloSpacing.medium)
        .padding(.bottom, FaloSpacing.small)
        .background(BonsaiWorldColors.canvas)
    }
}
