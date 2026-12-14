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
        let live = GardenSensorDashboard.merged(
            telldusService.dashboardRows { id in
                library.locationName(for: id)
            },
            rainPointService.dashboardRows { id in
                library.locationName(for: id)
            }
        )
        if !live.isEmpty { return live }
        #if targetEnvironment(simulator)
        return Self.simulatorPreviewGroups
        #else
        return live
        #endif
    }

    var body: some View {
        Group {
            if GardenSensorDashboard.showsCard || showsSimulatorPreview {
                content
                    .task {
                        await telldusService.refreshIfNeeded()
                        await rainPointService.refreshIfNeeded()
                    }
            }
        }
    }

    private var showsSimulatorPreview: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    #if targetEnvironment(simulator)
    /// Temporary — remove once translucency check is done.
    private static var simulatorPreviewGroups: [TelldusDashboardGroup] {
        [
            TelldusDashboardGroup(
                id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
                locationName: "Under altan",
                sensors: [
                    TelldusDashboardRow(
                        id: "sim-ute",
                        providerName: "Telldus",
                        sensorName: "Ute",
                        temperature: "5,1°",
                        humidity: nil,
                        rain: nil,
                        wind: nil,
                        detail: nil
                    )
                ]
            ),
            TelldusDashboardGroup(
                id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
                locationName: "Wiilab Heat -tent",
                sensors: [
                    TelldusDashboardRow(
                        id: "sim-tent",
                        providerName: "Telldus",
                        sensorName: "Klima Varmetelt Willab Drivhus",
                        temperature: "5,3°",
                        humidity: "68,6 %",
                        rain: nil,
                        wind: nil,
                        detail: nil
                    )
                ]
            ),
            TelldusDashboardGroup(
                id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
                locationName: "Willab Garden",
                sensors: [
                    TelldusDashboardRow(
                        id: "sim-willab",
                        providerName: "Telldus",
                        sensorName: "Klima Willab Drivhus",
                        temperature: "-1,0°",
                        humidity: "72,4 %",
                        rain: nil,
                        wind: nil,
                        detail: nil
                    ),
                    TelldusDashboardRow(
                        id: "sim-drivus",
                        providerName: "Telldus",
                        sensorName: "Drivus Willab",
                        temperature: "18,5°",
                        humidity: "43 %",
                        rain: nil,
                        wind: nil,
                        detail: nil
                    )
                ]
            )
        ]
    }
    #endif

    @ViewBuilder
    private var content: some View {
        if !groups.isEmpty {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                sectionHeader
                VStack(alignment: .leading, spacing: FaloSpacing.large) {
                    ForEach(groups) { group in
                        locationSection(group)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(FaloSpacing.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    homeCardFill,
                    in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                )
            }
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

    /// Same wash as Attention / Alerts / Care Calendar — logo shows through.
    private var homeCardFill: Color {
        BonsaiWorldColors.surface.opacity(0.92)
    }

    private var sectionHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Garden sensors".uppercased())
                .font(FaloCardTypography.sectionTitle)
                .tracking(FaloCardTypography.sectionTitleTracking)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
    }

    private func locationSection(_ group: TelldusDashboardGroup) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(group.locationName)
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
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
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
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
            return BonsaiWorldColors.canvas.opacity(0.92)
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
                .padding(FaloSpacing.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    homeCardFill,
                    in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                )
        }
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
