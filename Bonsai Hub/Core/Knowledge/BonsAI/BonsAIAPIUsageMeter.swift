//
//  BonsAIAPIUsageMeter.swift
//  Bonsai World
//
//  Live API usage for Add-on + BonsAI. Session tokens/cost come from each reply.
//  Neither Claude nor OpenAI expose prepaid credit balance to a normal API key —
//  we show rate-limit remaining from the last response, plus a billing link.
//

import Foundation
import Observation

@MainActor
@Observable
final class BonsAIAPIUsageMeter {
    static let shared = BonsAIAPIUsageMeter()

    struct ProviderTotals: Equatable {
        var inputTokens: Int = 0
        var outputTokens: Int = 0
        var estimatedUSD: Double = 0
        var requestCount: Int = 0
        /// From last HTTP response headers (tokens), when the provider sends them.
        var rateLimitTokensRemaining: Int?
        var rateLimitRequestsRemaining: Int?
        var lastUpdated: Date?
    }

    private(set) var anthropic = ProviderTotals()
    private(set) var openAI = ProviderTotals()
    /// Refresh tick so banners re-read provider selection.
    private(set) var clock = Date.now

    var active: ProviderTotals {
        switch BonsAIAPIConfiguration.provider {
        case .anthropic: anthropic
        case .openAI: openAI
        }
    }

    var billingURL: URL {
        billingURL(for: BonsAIAPIConfiguration.provider)
    }

    func billingURL(for provider: BonsAIAPIProvider) -> URL {
        switch provider {
        case .anthropic:
            URL(string: "https://console.anthropic.com/settings/billing")!
        case .openAI:
            URL(string: "https://platform.openai.com/settings/organization/billing")!
        }
    }

    var creditsLeftSummary: String {
        // Standard API keys cannot read prepaid balance from Claude or OpenAI.
        "Credits left: not available from API — open billing"
    }

    var sessionSummary: String {
        sessionSummary(for: BonsAIAPIConfiguration.provider)
    }

    func sessionSummary(for provider: BonsAIAPIProvider) -> String {
        let t = totals(for: provider)
        let tokens = t.inputTokens + t.outputTokens
        if t.requestCount == 0 {
            return "This session: no API use yet"
        }
        let cost = String(format: "$%.4f", t.estimatedUSD)
        return "This session: \(tokens) tokens · ~\(cost) · \(t.requestCount) Ask"
    }

    var rateLimitSummary: String? {
        rateLimitSummary(for: BonsAIAPIConfiguration.provider)
    }

    func rateLimitSummary(for provider: BonsAIAPIProvider) -> String? {
        let t = totals(for: provider)
        guard t.rateLimitTokensRemaining != nil || t.rateLimitRequestsRemaining != nil else {
            return nil
        }
        var parts: [String] = []
        if let tokens = t.rateLimitTokensRemaining {
            parts.append("\(tokens) tokens")
        }
        if let requests = t.rateLimitRequestsRemaining {
            parts.append("\(requests) requests")
        }
        return "Rate limit left: " + parts.joined(separator: " · ")
    }

    func totals(for provider: BonsAIAPIProvider) -> ProviderTotals {
        switch provider {
        case .anthropic: anthropic
        case .openAI: openAI
        }
    }

    func noteProviderChanged() {
        clock = .now
    }

    func recordUsage(
        provider: BonsAIAPIProvider,
        model: String,
        inputTokens: Int,
        outputTokens: Int,
        http: HTTPURLResponse?
    ) {
        let cost = Self.estimateUSD(
            provider: provider,
            model: model,
            inputTokens: inputTokens,
            outputTokens: outputTokens
        )
        switch provider {
        case .anthropic:
            anthropic.inputTokens += max(0, inputTokens)
            anthropic.outputTokens += max(0, outputTokens)
            anthropic.estimatedUSD += cost
            anthropic.requestCount += 1
            anthropic.lastUpdated = .now
            applyRateLimits(http: http, into: &anthropic, provider: .anthropic)
        case .openAI:
            openAI.inputTokens += max(0, inputTokens)
            openAI.outputTokens += max(0, outputTokens)
            openAI.estimatedUSD += cost
            openAI.requestCount += 1
            openAI.lastUpdated = .now
            applyRateLimits(http: http, into: &openAI, provider: .openAI)
        }
        clock = .now
    }

    func resetSession() {
        anthropic = ProviderTotals()
        openAI = ProviderTotals()
        clock = .now
    }

    func resetSession(for provider: BonsAIAPIProvider) {
        switch provider {
        case .anthropic: anthropic = ProviderTotals()
        case .openAI: openAI = ProviderTotals()
        }
        clock = .now
    }

    private func applyRateLimits(
        http: HTTPURLResponse?,
        into totals: inout ProviderTotals,
        provider: BonsAIAPIProvider
    ) {
        guard let http else { return }
        switch provider {
        case .anthropic:
            if let value = http.value(forHTTPHeaderField: "anthropic-ratelimit-tokens-remaining"),
               let n = Int(value) {
                totals.rateLimitTokensRemaining = n
            }
            if let value = http.value(forHTTPHeaderField: "anthropic-ratelimit-requests-remaining"),
               let n = Int(value) {
                totals.rateLimitRequestsRemaining = n
            }
        case .openAI:
            if let value = http.value(forHTTPHeaderField: "x-ratelimit-remaining-tokens"),
               let n = Int(value) {
                totals.rateLimitTokensRemaining = n
            }
            if let value = http.value(forHTTPHeaderField: "x-ratelimit-remaining-requests"),
               let n = Int(value) {
                totals.rateLimitRequestsRemaining = n
            }
        }
    }

    /// Rough list prices for on-device estimate only — not a bill.
    private static func estimateUSD(
        provider: BonsAIAPIProvider,
        model: String,
        inputTokens: Int,
        outputTokens: Int
    ) -> Double {
        let (inPerM, outPerM): (Double, Double) = {
            switch provider {
            case .anthropic:
                if model.contains("opus") { return (15, 75) }
                return (3, 15) // Sonnet-class default
            case .openAI:
                if model.contains("mini") { return (0.15, 0.60) }
                return (2.50, 10) // gpt-4o-class default
            }
        }()
        return (Double(inputTokens) / 1_000_000) * inPerM
            + (Double(outputTokens) / 1_000_000) * outPerM
    }
}
