//
//  BonsAIAddOnSettingsView.swift
//  Bonsai World
//
//  My World → Catalog → API Add-on — BonsAI | Other APIs.
//

import SwiftUI

private enum APIAddOnCategory: String, CaseIterable, Identifiable {
    case bonsAI
    case otherAPIs

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bonsAI: "BonsAI"
        case .otherAPIs: "Other APIs"
        }
    }
}

struct BonsAIAddOnSettingsView: View {
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService

    @State private var category: APIAddOnCategory = .bonsAI
    @State private var installed: [BonsAIAPIProvider] = BonsAIAPIConfiguration.installedProviders
    @State private var refreshID = UUID()
    @State private var showAddPicker = false
    @State private var telldusInstalled = TelldusAPIConfiguration.isInstalled
    @State private var rainPointInstalled = RainPointAPIConfiguration.isInstalled

    private var availableToAdd: [BonsAIAPIProvider] {
        BonsAIAPIConfiguration.availableProvidersToAdd
    }

    private var locationChoices: [(id: UUID, name: String)] {
        referenceData.locations
            .map { ($0.id, $0.name) }
            .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                categoryBox

                switch category {
                case .bonsAI:
                    bonsAISection
                case .otherAPIs:
                    otherAPIsSection
                }
            }
            .padding(.horizontal, DashboardSpacing.pageInset)
            .padding(.vertical, FaloSpacing.medium)
        }
        .faloScrollSurface()
        .bonsaiWorkspaceNavigationTitle("API Add-on")
        .onAppear {
            reloadInstalled()
            telldusInstalled = TelldusAPIConfiguration.isInstalled
            rainPointInstalled = RainPointAPIConfiguration.isInstalled
        }
        .confirmationDialog(addDialogTitle, isPresented: $showAddPicker, titleVisibility: .visible) {
            switch category {
            case .bonsAI:
                ForEach(availableToAdd) { option in
                    Button(option.title) {
                        BonsAIAPIConfiguration.addAddOn(option)
                        BonsAIAPIUsageMeter.shared.noteProviderChanged()
                        reloadInstalled()
                    }
                }
            case .otherAPIs:
                ForEach(GardenOtherAPIAddOn.availableToAdd) { option in
                    Button(option.title) {
                        installOtherAPI(option)
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(addDialogMessage)
        }
    }

    private var categoryBox: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("API category")
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Picker("API category", selection: $category) {
                ForEach(APIAddOnCategory.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
    }

    @ViewBuilder
    private var bonsAISection: some View {
        introBox
        dialogsBox

        ForEach(installed) { provider in
            BonsAIAddOnProviderCard(provider: provider) {
                reloadInstalled()
            }
            .id("\(provider.rawValue)-\(refreshID)")
        }

        addAddOnControl
    }

    @ViewBuilder
    private var otherAPIsSection: some View {
        Text("Garden and place APIs. Each add-on has its own keys. Check a sensor and pick a Location — then it appears on Dashboard.")
            .font(FaloTypography.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(FaloSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                BonsaiWorldColors.surface,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )

        if telldusInstalled {
            TelldusAddOnCard(locations: locationChoices) {
                telldusInstalled = false
            }
        }
        if rainPointInstalled {
            RainPointAddOnCard(locations: locationChoices) {
                rainPointInstalled = false
            }
        }

        addAddOnControl
    }

    private var introBox: some View {
        Text("Optional cloud API for BonsAI. Without a key, Mac uses Apple Intelligence. iPhone needs a key to use BonsAI. Keys stay on this device only. Image generation always uses the OpenAI key.")
            .font(FaloTypography.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(FaloSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                BonsaiWorldColors.surface,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
    }

    private var dialogsBox: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text("BonsAI dialogs")
                .font(FaloTypography.cardRowTitle)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            ForEach(Array(BonsAIDialogStorageCopy.noticeParagraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(.init(paragraph))
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
    }

    private var addAddOnControl: some View {
        Button {
            showAddPicker = true
        } label: {
            Label("Add add-on", systemImage: "plus")
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(FaloSpacing.medium)
                .background(
                    BonsaiWorldColors.surface,
                    in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .help(addHelp)
    }

    private var addDialogTitle: String {
        category == .bonsAI ? "Add add-on" : "Add other API"
    }

    private var addDialogMessage: String {
        switch category {
        case .bonsAI:
            if availableToAdd.isEmpty {
                return "Claude and OpenAI are already added. Remove one first to add it again."
            }
            return "Choose which API to add."
        case .otherAPIs:
            if GardenOtherAPIAddOn.availableToAdd.isEmpty {
                return "Telldus Live and RainPoint Home are already added. Remove one first to add it again."
            }
            return "Choose which garden API to add. Each one uses its own keys."
        }
    }

    private var addHelp: String {
        switch category {
        case .bonsAI:
            return availableToAdd.isEmpty
                ? "Claude and OpenAI are already added. Remove one first to add it again."
                : "Add Claude or OpenAI"
        case .otherAPIs:
            return GardenOtherAPIAddOn.availableToAdd.isEmpty
                ? "All garden APIs are already added."
                : "Add Telldus Live or RainPoint Home"
        }
    }

    private func installOtherAPI(_ option: GardenOtherAPIAddOn) {
        switch option {
        case .telldusLive:
            TelldusAPIConfiguration.install()
            telldusInstalled = true
            Task { await telldusService.refreshIfNeeded(force: true) }
        case .rainPointHome:
            RainPointAPIConfiguration.install()
            rainPointInstalled = true
            Task { await rainPointService.refreshIfNeeded(force: true) }
        }
    }

    private func reloadInstalled() {
        installed = BonsAIAPIConfiguration.installedProviders
        refreshID = UUID()
    }
}
