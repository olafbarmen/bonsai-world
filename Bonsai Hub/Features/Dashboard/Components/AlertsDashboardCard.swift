//
//  AlertsDashboardCard.swift
//  Bonsai World
//
//  Dashboard Alerts — overdue Tasks, Care seasonal gaps (Winter / Spring /
//  Greenhouse / Placement), and weather risks. Same WeatherService snapshot
//  as the Weather card.
//

import SwiftUI

struct AlertsDashboardCard: View {
    var prominence: DashboardCardProminence = .primary
    var fillsRowHeight: Bool = false

    @Environment(WeatherService.self) private var weatherService
    @Environment(CareNotificationService.self) private var careNotificationService
    @Environment(TreeService.self) private var treeService
    @Environment(WorkService.self) private var workService
    @Environment(AppState.self) private var appState
    @Environment(UserProfileStore.self) private var profile
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(WinterCareService.self) private var winterCare
    @Environment(SpringCareService.self) private var springCare
    @Environment(GreenhouseCareService.self) private var greenhouseCare
    @Environment(GrowingIntelligenceService.self) private var growingIntelligence
    @Environment(\.scenePhase) private var scenePhase

    @State private var presentedSeasonalAlert: SeasonalAlertActive?

    var body: some View {
        // Snapshot once per body — overdue/pendingOccurrences is expensive if repeated.
        let snapshot = weatherService.snapshot
        let showOverdue = MacNotificationPreferences.delivery(for: .overdueCare).showsInApp
        let overdueInApp = showOverdue
            ? careNotificationService.inAppOccurrences(due: .overdue)
            : []
        let overdueCount = overdueInApp.count
        let weatherRisks: [String] = {
            guard MacNotificationPreferences.delivery(for: .weatherCare).showsInApp else { return [] }
            return snapshot.map { WeatherRiskAssessment.todaysRisks(for: $0) } ?? []
        }()
        let healthAttentionCount = treeService.trees.filter {
            $0.isInCare
                && ($0.healthStatus == .needsAttention || $0.healthStatus == .recovering)
        }.count
        let showRepotting = MacNotificationPreferences.delivery(
            forWorkTypeID: CanonicalWorkTypeID.repotting
        ).showsInApp
        let overdueRepottingCount = showRepotting
            ? overdueInApp.filter { workService.isRepotting(workTypeID: $0.workTypeID) }.count
            : 0
        let winterCareCount = MacNotificationPreferences.delivery(for: .winterCare).showsInApp
            ? winterCare.treesNeedingWinterCare(snapshot: snapshot).count
            : 0
        let springCareCount = MacNotificationPreferences.delivery(for: .springCare).showsInApp
            ? springCare.treesNeedingSpringCare().count
            : 0
        let greenhouseCount = MacNotificationPreferences.delivery(for: .greenhouseCheck).showsInApp
            ? greenhouseCare.locationsNeedingCheck().count
            : 0
        let winterActive = winterCare.isWinterCareActive(snapshot: snapshot)
        let springActive = springCare.isSpringCareActive()
        let placementGapCount = growingIntelligence.placementAdvice(
            winterCareActive: winterActive,
            springCareActive: springActive
        ).items.count
        let seasonalAlerts = SeasonalAlertPreferences.activeAlerts(
            trees: treeService.trees,
            garden: profile.defaultGarden
        )
        let hasAlerts = overdueCount > 0
            || healthAttentionCount > 0
            || overdueRepottingCount > 0
            || winterCareCount > 0
            || springCareCount > 0
            || greenhouseCount > 0
            || placementGapCount > 0
            || !weatherRisks.isEmpty
            || !seasonalAlerts.isEmpty

        DashboardCard(id: .alerts, prominence: prominence, fillsRowHeight: fillsRowHeight, compact: true) {
            if !hasAlerts {
                DashboardEmptyMessage(text: "No active alerts")
            } else {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    if overdueCount > 0 {
                        careMetricRow(
                            title: "Overdue",
                            value: "\(overdueCount)",
                            systemImage: "exclamationmark.circle",
                            emphasized: true
                        ) {
                            appState.selectSection(.tasksOverdue)
                        }
                    }

                    if healthAttentionCount > 0 {
                        careMetricRow(
                            title: "Health",
                            value: "\(healthAttentionCount)",
                            systemImage: TreeHealthStatus.needsAttention.systemImage,
                            emphasized: true
                        ) {
                            appState.selectSection(.careTreeHealth)
                        }
                    }

                    if overdueRepottingCount > 0 {
                        careMetricRow(
                            title: "Repotting overdue",
                            value: "\(overdueRepottingCount)",
                            systemImage: "arrow.triangle.2.circlepath",
                            emphasized: true
                        ) {
                            appState.selectSection(.careRepotting)
                        }
                    }

                    if winterCareCount > 0 {
                        careMetricRow(
                            title: "Winter Care",
                            value: "\(winterCareCount)",
                            systemImage: "snowflake"
                        ) {
                            appState.selectSection(.careWinter)
                        }
                    }

                    if springCareCount > 0 {
                        careMetricRow(
                            title: "Spring Care",
                            value: "\(springCareCount)",
                            systemImage: "leaf"
                        ) {
                            appState.selectSection(.careSpring)
                        }
                    }

                    if greenhouseCount > 0 {
                        careMetricRow(
                            title: "Greenhouse check",
                            value: "\(greenhouseCount)",
                            systemImage: "thermometer.sun"
                        ) {
                            appState.selectSection(.careSpring)
                        }
                    }

                    if placementGapCount > 0 {
                        careMetricRow(
                            title: "Placement gaps",
                            value: "\(placementGapCount)",
                            systemImage: "mappin.and.ellipse"
                        ) {
                            appState.selectSection(.carePlacement)
                        }
                    }

                    ForEach(weatherRisks, id: \.self) { risk in
                        DashboardCardTapButton {
                            openWeatherRisks()
                        } label: {
                            DashboardMetricRow(
                                title: risk,
                                systemImage: "exclamationmark.triangle",
                                systemImageColor: BonsaiWorldColors.statusWarning,
                                compact: true
                            )
                        }
                    }

                    ForEach(seasonalAlerts) { alert in
                        careMetricRow(
                            title: alert.title,
                            value: "\(alert.treeCount)",
                            systemImage: "leaf.circle"
                        ) {
                            presentedSeasonalAlert = alert
                        }
                    }
                }
            }
        }
        .sheet(item: $presentedSeasonalAlert) { alert in
            SeasonalAlertDetailSheet(
                alert: alert,
                onOpenHandbook: {
                    if let topic = alert.definition.handbookTopic {
                        presentedSeasonalAlert = nil
                        appState.openHandbookTopic(topic)
                    }
                },
                onOpenSettings: {
                    presentedSeasonalAlert = nil
                    appState.selectedSettingsPane = .seasonalAlerts
                    appState.selectSection(.settings)
                },
                onOpenTree: { treeID in
                    presentedSeasonalAlert = nil
                    appState.treeDetailSegment = .overview
                    appState.showTreeFromMap(treeID: treeID)
                },
                onDismissForPhase: {
                    SeasonalAlertPreferences.dismissForCurrentPhase(alert.definition.id)
                    presentedSeasonalAlert = nil
                },
                onDismiss: {
                    presentedSeasonalAlert = nil
                }
            )
        }
        .task {
            await weatherService.refreshIfNeeded()
            // One-shot demo sheet so the grower can see the alert chrome after build.
            if UserDefaults.standard.bool(forKey: "falo.seasonalAlerts.presentDemoSheet") {
                UserDefaults.standard.set(false, forKey: "falo.seasonalAlerts.presentDemoSheet")
                if let first = seasonalAlerts.first
                    ?? SeasonalAlertCatalog.builtIn.first.map({
                        SeasonalAlertActive(
                            definition: $0,
                            treeCount: max(
                                1,
                                SeasonalAlertCatalog.matchingTreeCount(
                                    trees: treeService.trees,
                                    group: $0.group
                                )
                            )
                        )
                    }) {
                    presentedSeasonalAlert = first
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            Task { await weatherService.refreshIfNeeded() }
        }
    }

    @ViewBuilder
    private func careMetricRow(
        title: String,
        value: String,
        systemImage: String,
        emphasized: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        DashboardCardTapButton(action: action) {
            DashboardMetricRow(
                title: title,
                value: value,
                systemImage: systemImage,
                isEmphasized: emphasized,
                compact: true
            )
            .foregroundStyle(emphasized ? BonsaiWorldColors.statusAttention : .primary)
        }
    }

    /// Weather is keyed to the default Garden — open that Garden’s Locations map.
    private func openWeatherRisks() {
        let gardenID = profile.defaultGarden?.id
        let focusLocation = referenceData.locations
            .filter { location in
                guard location.gardenID == gardenID else { return false }
                return location.geographicPosition != nil
            }
            .sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            .first

        if let focusLocation {
            appState.showLocationOnMap(locationID: focusLocation.id)
        } else {
            appState.selectSection(.locationsPlaces)
        }
    }
}
