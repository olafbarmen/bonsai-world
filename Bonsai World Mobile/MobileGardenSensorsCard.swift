//
//  MobileGardenSensorsCard.swift
//  Bonsai World
//
//  Home — Telldus sensors: Location headings, each sensor in its own card.
//  Hidden until API keys are set.
//

import SwiftUI

struct MobileGardenSensorsCard: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService

    private var groups: [TelldusDashboardGroup] {
        GardenSensorDashboard.merged(
            telldusService.dashboardRows { id in
                library.locationName(for: id)
            },
            rainPointService.dashboardRows { id in
                library.locationName(for: id)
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
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                BonsaiWorldColors.surface,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
        } else if (TelldusAPIConfiguration.isInstalled && (telldusService.state == .idle || telldusService.state == .loading))
                    || (RainPointAPIConfiguration.isInstalled && (rainPointService.state == .idle || rainPointService.state == .loading)) {
            statusCard {
                Text("Loading sensors…")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
        } else {
            statusCard {
                Text("No sensors on Home yet. My World → API Add-on → Other APIs.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var sectionHeader: some View {
        HStack {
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
            BonsaiWorldColors.canvas,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .fixedSize(horizontal: true, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.providerName), \(row.sensorName), \(metricsLine(row))")
    }

    private func statusCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            sectionHeader
            content()
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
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
