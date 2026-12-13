//
//  MobileAlertsListView.swift
//  Bonsai World
//
//  Full Alerts list — same rows as Home Alerts card, not Care.
//

import SwiftUI

struct MobileHomeAlertRow: Identifiable, Hashable {
    var id: String
    var title: String
    var value: String?
    var systemImage: String
    var route: MobileRoute
}

enum MobileHomeAlerts {
    @MainActor
    static func rows(library: DemoLibrary, weather: MobileWeatherService) -> [MobileHomeAlertRow] {
        var rows: [MobileHomeAlertRow] = []
        let overdueInApp = library.notificationTasks(due: .overdue, channel: .inAppOnly)
        if MobileNotificationPreferences.delivery(for: .overdueCare).showsInApp, !overdueInApp.isEmpty {
            rows.append(
                MobileHomeAlertRow(
                    id: "overdue",
                    title: "Overdue",
                    value: overdueInApp.count.formatted(),
                    systemImage: "exclamationmark.circle",
                    route: .tasks
                )
            )
        }
        let health = library.treesNeedingAttention.count
        if health > 0 {
            rows.append(
                MobileHomeAlertRow(
                    id: "health",
                    title: "Health",
                    value: health.formatted(),
                    systemImage: TreeHealthStatus.needsAttention.systemImage,
                    route: .carePage(.health)
                )
            )
        }
        let repotMode = MobileNotificationPreferences.delivery(forWorkTypeID: CanonicalWorkTypeID.repotting)
        let repotting = overdueInApp.filter { $0.workTypeID == CanonicalWorkTypeID.repotting }.count
        if repotMode.showsInApp, repotting > 0 {
            rows.append(
                MobileHomeAlertRow(
                    id: "repotting",
                    title: "Repotting overdue",
                    value: repotting.formatted(),
                    systemImage: "arrow.triangle.2.circlepath",
                    route: .carePage(.repotting)
                )
            )
        }
        let winter = library.treesNeedingWinterCareChecklist(snapshot: weather.snapshot).count
        if MobileNotificationPreferences.delivery(for: .winterCare).showsInApp, winter > 0 {
            rows.append(
                MobileHomeAlertRow(
                    id: "winter",
                    title: "Winter Care",
                    value: winter.formatted(),
                    systemImage: "snowflake",
                    route: .carePage(.winter)
                )
            )
        }
        let spring = library.treesNeedingSpringCareChecklist().count
        if MobileNotificationPreferences.delivery(for: .springCare).showsInApp, spring > 0 {
            rows.append(
                MobileHomeAlertRow(
                    id: "spring",
                    title: "Spring Care",
                    value: spring.formatted(),
                    systemImage: "leaf",
                    route: .carePage(.spring)
                )
            )
        }
        let greenhouse = library.locationsNeedingGreenhouseSpringCheck().count
        if MobileNotificationPreferences.delivery(for: .greenhouseCheck).showsInApp, greenhouse > 0 {
            rows.append(
                MobileHomeAlertRow(
                    id: "greenhouse",
                    title: "Greenhouse check",
                    value: greenhouse.formatted(),
                    systemImage: "thermometer.sun",
                    route: .carePage(.spring)
                )
            )
        }
        let placement = library.placementGapTrees().count
        if placement > 0 {
            rows.append(
                MobileHomeAlertRow(
                    id: "placement",
                    title: "Placement gaps",
                    value: placement.formatted(),
                    systemImage: "mappin.and.ellipse",
                    route: .carePage(.placement)
                )
            )
        }
        if MobileNotificationPreferences.delivery(for: .weatherCare).showsInApp,
           let snapshot = weather.snapshot {
            for risk in WeatherRiskAssessment.todaysRisks(for: snapshot) {
                rows.append(
                    MobileHomeAlertRow(
                        id: "weather-\(risk)",
                        title: risk,
                        value: nil,
                        systemImage: "exclamationmark.triangle",
                        route: .locations
                    )
                )
            }
        }
        if MobileNotificationPreferences.delivery(for: .seasonalAlerts).showsInApp {
            for alert in SeasonalAlertPreferences.activeAlerts(
                trees: library.trees,
                garden: library.defaultGarden
            ) {
                rows.append(
                    MobileHomeAlertRow(
                        id: "seasonal-\(alert.id)",
                        title: alert.title,
                        value: alert.treeCount.formatted(),
                        systemImage: "leaf.circle",
                        route: .seasonalAlert(alert.definition.id)
                    )
                )
            }
        }
        return rows
    }

    static func iconColor(for systemImage: String) -> Color {
        if systemImage.contains("exclamationmark.triangle") {
            return BonsaiWorldColors.statusWarning
        }
        if systemImage == "exclamationmark.circle"
            || systemImage == TreeHealthStatus.needsAttention.systemImage {
            return BonsaiWorldColors.statusAttention
        }
        return BonsaiWorldColors.accent
    }
}

struct MobileAlertsListView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.appendMobileRoute) private var appendMobileRoute

    @State private var weather = MobileWeatherService()

    private var rows: [MobileHomeAlertRow] {
        MobileHomeAlerts.rows(library: library, weather: weather)
    }

    var body: some View {
        Group {
            if rows.isEmpty {
                ContentUnavailableView {
                    Label("No active alerts", systemImage: "checkmark.circle")
                } description: {
                    Text("When care, seasonal reminders, or weather needs attention, it shows up here.")
                }
            } else {
                List {
                    Section {
                        ForEach(rows) { row in
                            Button {
                                appendMobileRoute(row.route)
                            } label: {
                                HStack(spacing: FaloSpacing.small) {
                                    Image(systemName: row.systemImage)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(MobileHomeAlerts.iconColor(for: row.systemImage))
                                        .frame(width: 22, alignment: .center)
                                    Text(row.title)
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                        .multilineTextAlignment(.leading)
                                    Spacer(minLength: 0)
                                    if let value = row.value {
                                        Text(value)
                                            .font(FaloCardTypography.sectionTitle)
                                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                                            .monospacedDigit()
                                    }
                                    Image(systemName: "chevron.right")
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(BonsaiWorldColors.surface)
                            .accessibilityLabel(accessibilityLabel(for: row))
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Alerts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: "Alerts",
                    message: "Overdue work, trees that need attention, seasonal reminders, and weather risks. Open a row to go to Tasks, Care, Handbook, or a tree."
                )
            }
        }
        .task {
            let garden = library.defaultGarden
            await weather.refreshIfNeeded(
                latitude: garden?.latitude,
                longitude: garden?.longitude
            )
            library.refreshWeatherAlertsNotification(using: weather)
        }
    }

    private func accessibilityLabel(for row: MobileHomeAlertRow) -> String {
        if let value = row.value {
            return "\(row.title), \(value)"
        }
        return row.title
    }
}

#Preview {
    NavigationStack {
        MobileAlertsListView()
    }
    .environment(DemoLibrary.preview)
}
