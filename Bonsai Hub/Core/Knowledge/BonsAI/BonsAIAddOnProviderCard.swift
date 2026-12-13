//
//  BonsAIAddOnProviderCard.swift
//  Bonsai World
//
//  One Add-on box per cloud provider — key, model, create link, usage.
//

import SwiftUI

struct BonsAIAddOnProviderCard: View {
    let provider: BonsAIAPIProvider
    var onRemoved: () -> Void

    @State private var modelID: String = ""
    @State private var apiKey = ""
    @State private var isRevealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(provider.title)
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            Picker("Model", selection: $modelID) {
                ForEach(BonsAIAPIConfiguration.models(for: provider)) { option in
                    Text(option.title).tag(option.modelID)
                }
            }
            .onChange(of: modelID) { _, newValue in
                BonsAIAPIConfiguration.setModelID(newValue, for: provider)
                BonsAIAPIUsageMeter.shared.noteProviderChanged()
            }

            Text(BonsAIAPIConfiguration.hasAPIKey(for: provider) ? "Key: saved" : "Key: missing")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            HStack {
                Group {
                    if isRevealed {
                        TextField("Paste \(provider.title) API key", text: $apiKey)
                    } else {
                        SecureField("Paste \(provider.title) API key", text: $apiKey)
                    }
                }
                #if os(macOS)
                .textFieldStyle(.roundedBorder)
                #endif
                .onChange(of: apiKey) { _, newValue in
                    BonsAIAPIConfiguration.setAPIKey(newValue, for: provider)
                    BonsAIAPIUsageMeter.shared.noteProviderChanged()
                }

                #if os(macOS)
                Button(isRevealed ? "Hide" : "Show") {
                    isRevealed.toggle()
                }
                .buttonStyle(.borderless)
                #endif
            }

            #if !os(macOS)
            Toggle("Show key", isOn: $isRevealed)
            #endif

            Link(provider.createAPIKeyLinkTitle, destination: provider.createAPIKeyURL)
                .font(FaloTypography.caption)

            BonsAIAPIUsageBanner(showsReset: true, provider: provider)

            HStack {
                Button("Clear key") {
                    apiKey = ""
                    BonsAIAPIConfiguration.setAPIKey(nil, for: provider)
                    BonsAIAPIUsageMeter.shared.noteProviderChanged()
                }
                .disabled(!BonsAIAPIConfiguration.hasAPIKey(for: provider) && apiKey.isEmpty)
                #if os(macOS)
                .buttonStyle(.borderless)
                #endif

                Spacer(minLength: 0)

                Button("Remove add-on", role: .destructive) {
                    BonsAIAPIConfiguration.removeAddOn(provider)
                    BonsAIAPIUsageMeter.shared.noteProviderChanged()
                    onRemoved()
                }
                #if os(macOS)
                .buttonStyle(.borderless)
                #endif
            }
            .font(FaloTypography.caption)
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .onAppear {
            modelID = BonsAIAPIConfiguration.storedModelID(for: provider)
            apiKey = BonsAIAPIConfiguration.apiKey(for: provider) ?? ""
        }
    }
}
