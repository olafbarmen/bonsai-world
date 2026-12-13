//
//  BonsAIStatusChrome.swift
//  Bonsai World
//
//  Two boxes above BonsAI: API status (follows Use API / provider) + notice text.
//  Mac can show Free · Apple Intelligence when Use API is off. iPhone has no free path.
//

import SwiftUI

enum BonsAIStatusAPIMode: Equatable {
    /// Mac only — Use API off.
    case freeAppleIntelligence
    case anthropic
    case openAI
    /// iPhone when Use API is off (no Apple Intelligence path).
    case needsUseAPI
}

struct BonsAIStatusChrome: View {
    var mode: BonsAIStatusAPIMode
    /// Full usage block with Reset — Add-on uses the older banner instead.
    var showsUsageDetails: Bool = true

    private var meter: BonsAIAPIUsageMeter { BonsAIAPIUsageMeter.shared }

    var body: some View {
        let _ = meter.clock
        #if os(macOS)
        // Side-by-side keeps vertical space for the dialog split.
        HStack(alignment: .top, spacing: FaloSpacing.small) {
            apiBox
            textBox
        }
        .fixedSize(horizontal: false, vertical: true)
        #else
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            apiBox
            textBox
        }
        .fixedSize(horizontal: false, vertical: true)
        #endif
    }

    private var apiBox: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(apiTitle)
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            Text(apiBody)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if showsUsageDetails {
                switch mode {
                case .freeAppleIntelligence, .needsUseAPI:
                    EmptyView()
                case .anthropic, .openAI:
                    Text(sessionLine(for: mode))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(2)
                    HStack(spacing: FaloSpacing.small) {
                        Text(keyLine(for: mode))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                        Spacer(minLength: 0)
                        Link("Billing", destination: billingURL(for: mode))
                            .font(FaloTypography.caption)
                    }
                }
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
    }

    private var textBox: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            ForEach(Array(noticeParagraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph.replacingOccurrences(of: "**", with: ""))
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(4)
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
    }

    private var apiTitle: String {
        switch mode {
        case .freeAppleIntelligence:
            return "Free · Apple Intelligence"
        case .anthropic:
            return "Claude (Anthropic)"
        case .openAI:
            return "OpenAI"
        case .needsUseAPI:
            return "Use API"
        }
    }

    private var apiBody: String {
        switch mode {
        case .freeAppleIntelligence:
            return "This Ask uses Apple Intelligence on this Mac. Select Use API to spend Claude or OpenAI credits."
        case .anthropic:
            return "This Ask uses your Claude API key. Image generation still needs the OpenAI key."
        case .openAI:
            return "This Ask uses your OpenAI API key. Image generation also uses OpenAI."
        case .needsUseAPI:
            return "On iPhone, select Use API and choose Claude or OpenAI. Add keys in Add-on."
        }
    }

    private var noticeParagraphs: [String] {
        switch mode {
        case .freeAppleIntelligence:
            return [
                BonsAIDialogStorageCopy.freeFirstNotice,
                BonsAIDialogStorageCopy.deviceOnlySummary,
                BonsAIDialogStorageCopy.saveToImages
            ]
        case .anthropic:
            return [
                BonsAIDialogStorageCopy.deviceOnlySummary,
                BonsAIDialogStorageCopy.saveToImages,
                BonsAIDialogStorageCopy.imageGenerationNotice
            ]
        case .openAI:
            return [
                BonsAIDialogStorageCopy.deviceOnlySummary,
                BonsAIDialogStorageCopy.saveToImages,
                "Image generation and OpenAI chat use your OpenAI key in Add-on."
            ]
        case .needsUseAPI:
            return [
                BonsAIDialogStorageCopy.deviceOnlySummary,
                BonsAIDialogStorageCopy.saveToImages,
                BonsAIDialogStorageCopy.imageGenerationNotice
            ]
        }
    }

    private func keyLine(for mode: BonsAIStatusAPIMode) -> String {
        switch mode {
        case .anthropic:
            return BonsAIAPIConfiguration.hasAPIKey(for: .anthropic) ? "Claude key: saved" : "Claude key: missing"
        case .openAI:
            return BonsAIAPIConfiguration.hasAPIKey(for: .openAI) ? "OpenAI key: saved" : "OpenAI key: missing"
        default:
            return ""
        }
    }

    private func sessionLine(for mode: BonsAIStatusAPIMode) -> String {
        let totals: BonsAIAPIUsageMeter.ProviderTotals
        switch mode {
        case .anthropic: totals = meter.anthropic
        case .openAI: totals = meter.openAI
        default: return ""
        }
        let tokens = totals.inputTokens + totals.outputTokens
        if totals.requestCount == 0 {
            return "This session: no API use yet"
        }
        return String(
            format: "This session: %d tokens · ~$%.4f · %d Ask",
            tokens,
            totals.estimatedUSD,
            totals.requestCount
        )
    }

    private func billingURL(for mode: BonsAIStatusAPIMode) -> URL {
        switch mode {
        case .openAI:
            return URL(string: "https://platform.openai.com/settings/organization/billing")!
        default:
            return URL(string: "https://console.anthropic.com/settings/billing")!
        }
    }
}

extension BonsAIStatusAPIMode {
    /// Mac: Use API off → Apple Intelligence. On → Claude or OpenAI from the Ask picker.
    static func mac(useAPI: Bool, provider: BonsAIAPIProvider) -> BonsAIStatusAPIMode {
        guard useAPI else { return .freeAppleIntelligence }
        switch provider {
        case .anthropic: return .anthropic
        case .openAI: return .openAI
        }
    }

    /// iPhone: no free path. Use API off → needs Use API. On → Claude or OpenAI.
    static func iPhone(useAPI: Bool, provider: BonsAIAPIProvider) -> BonsAIStatusAPIMode {
        guard useAPI else { return .needsUseAPI }
        switch provider {
        case .anthropic: return .anthropic
        case .openAI: return .openAI
        }
    }
}
