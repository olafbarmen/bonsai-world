//
//  BonsAIAPIUsageBanner.swift
//  Bonsai World
//
//  Live usage for Add-on (full) and BonsAI (compact).
//

import SwiftUI

struct BonsAIAPIUsageBanner: View {
    @Bindable private var meter = BonsAIAPIUsageMeter.shared
    var showsReset: Bool = false
    /// One–two lines for the BonsAI page; fuller block in Add-on.
    var compact: Bool = false
    /// When set, show only that provider’s usage (one Add-on box).
    var provider: BonsAIAPIProvider? = nil

    var body: some View {
        let _ = meter.clock
        Group {
            if compact {
                compactBody
            } else {
                fullBody
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var resolvedProvider: BonsAIAPIProvider {
        provider ?? BonsAIAPIConfiguration.provider
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                Text(meter.sessionSummary(for: resolvedProvider))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Link("Billing", destination: meter.billingURL(for: resolvedProvider))
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textSecondary)

            if let rate = meter.rateLimitSummary(for: resolvedProvider) {
                Text(rate)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .lineLimit(1)
            }
        }
    }

    private var fullBody: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(meter.sessionSummary(for: resolvedProvider))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            if let rate = meter.rateLimitSummary(for: resolvedProvider) {
                Text(rate)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                Text(meter.creditsLeftSummary)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Link("Open billing", destination: meter.billingURL(for: resolvedProvider))
                    .font(FaloTypography.caption)
            }

            if showsReset {
                Button("Reset this session") {
                    meter.resetSession(for: resolvedProvider)
                }
                .font(FaloTypography.caption)
                .buttonStyle(.borderless)
            }
        }
    }
}
