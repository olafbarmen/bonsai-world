//
//  GardenSensorsDashboardCard.swift
//  Bonsai World
//
//  Dashboard — Telldus sensors: Location headings, each sensor in its own card.
//  Hidden until Telldus Live is installed with complete keys.
//

import SwiftUI

struct GardenSensorsDashboardCard: View {
    var fillsRowHeight: Bool = false

    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(\.scenePhase) private var scenePhase

    private var groups: [TelldusDashboardGroup] {
        GardenSensorDashboard.merged(
            telldusService.dashboardRows { id in
                referenceData.location(id: id)?.name
            },
            rainPointService.dashboardRows { id in
                referenceData.location(id: id)?.name
            }
        )
    }

    var body: some View {
        Group {
            if GardenSensorDashboard.showsCard {
                content
                    .task {
                        await telldusService.refreshIfNeeded()
                        await rainPointService.refreshIfNeeded()
                    }
                    .onChange(of: scenePhase) { _, phase in
                        guard phase == .active else { return }
                        Task {
                            await telldusService.refreshIfNeeded()
                            await rainPointService.refreshIfNeeded()
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !groups.isEmpty {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                sectionHeader
                GardenSensorTwoColumn(spacing: FaloSpacing.small, rowSpacing: FaloSpacing.large) {
                    ForEach(groups) { group in
                        locationSection(group)
                    }
                }
            }
            .padding(FaloSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .dashboardCardChrome()
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Garden sensors")
        } else if isLoadingSensors {
            statusCard {
                Text("Loading sensors…")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        } else if let message = firstFailureMessage {
            statusCard {
                Text(message)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.statusAttention)
            }
        } else {
            statusCard {
                Text("No sensors on Dashboard yet. Open API Add-on → Other APIs, check a sensor, and pick a Location.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var isLoadingSensors: Bool {
        (TelldusAPIConfiguration.isInstalled && (telldusService.state == .idle || telldusService.state == .loading))
            || (RainPointAPIConfiguration.isInstalled && (rainPointService.state == .idle || rainPointService.state == .loading))
    }

    private var firstFailureMessage: String? {
        if case .failed(let message) = telldusService.state { return message }
        if case .failed(let message) = rainPointService.state { return message }
        return nil
    }

    private var sectionHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Garden sensors")
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Spacer(minLength: 0)
        }
    }

    private func locationSection(_ group: TelldusDashboardGroup) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(group.locationName)
                .font(FaloTypography.sectionHeading)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .accessibilityAddTraits(.isHeader)

            TelldusSensorWrap(spacing: FaloSpacing.small) {
                ForEach(group.sensors) { row in
                    sensorBox(row)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sensorBox(_ row: TelldusDashboardRow) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(row.providerName) / \(row.sensorName)")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .lineLimit(1)
            Text(metricsLine(row))
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
        .padding(.horizontal, FaloSpacing.small)
        .padding(.vertical, FaloSpacing.xSmall)
        .background(
            sensorTemperatureFill(for: row),
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .fixedSize(horizontal: true, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.providerName), \(row.sensorName), \(metricsLine(row))")
    }

    /// Below 0 °C: quiet critical red. At/above 0: quiet information blue.
    private func sensorTemperatureFill(for row: TelldusDashboardRow) -> Color {
        guard let celsius = row.temperatureCelsius else {
            return BonsaiWorldColors.canvas
        }
        if celsius < 0 {
            return BonsaiWorldColors.statusTintFill(BonsaiWorldColors.statusCritical)
        }
        return BonsaiWorldColors.statusTintFill(BonsaiWorldColors.statusInformation)
    }

    private func statusCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader
            content()
            if fillsRowHeight {
                Spacer(minLength: 0)
            }
        }
        .padding(FaloSpacing.medium)
        .frame(
            maxWidth: .infinity,
            maxHeight: fillsRowHeight ? .infinity : nil,
            alignment: .topLeading
        )
        .dashboardCardChrome()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Garden sensors")
    }

    private func metricsLine(_ row: TelldusDashboardRow) -> String {
        var parts: [String] = []
        if let temperature = row.temperature { parts.append(temperature) }
        if let humidity = row.humidity { parts.append(humidity) }
        if let rain = row.rain { parts.append("Rain \(rain)") }
        if let wind = row.wind { parts.append("Wind \(wind)") }
        return parts.isEmpty ? "No reading" : parts.joined(separator: " · ")
    }
}
