//
//  SoilStockListView.swift
//  Bonsai World
//
//  Soil → Stock list column (Pots pattern / CG1).
//

import SwiftUI

enum SoilStockListFilter: String, CaseIterable, Identifiable {
    case all
    case lowStock

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .lowStock: "Low stock"
        }
    }
}

struct SoilStockListView: View {
    @Environment(AppState.self) private var appState
    @Environment(SoilStockService.self) private var soilStock
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService
    @Environment(SeasonalPrepService.self) private var seasonalPrep

    @State private var search = ""
    @State private var filter: SoilStockListFilter = .all
    @State private var grainFilter: SoilGrainSizeBand?

    private var prepHintTasks: [CareTask] {
        seasonalPrep.pendingPrepTasks().filter {
            guard let kind = $0.libraryInventoryKind else { return false }
            return SeasonalPrepNavigation.showsOnSoilStock(kind)
        }
    }

    private var rows: [SoilStockItem] {
        soilStock.items
            .filter { filter == .all || $0.isLowStock }
            .filter { grainFilter == nil || $0.grainSize.band == grainFilter }
            .filter { item in
                let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !needle.isEmpty else { return true }
                let name = referenceData.soilComponent(id: item.componentID)?.name ?? ""
                return name.localizedCaseInsensitiveContains(needle)
                    || item.brand.localizedCaseInsensitiveContains(needle)
                    || item.supplier.localizedCaseInsensitiveContains(needle)
            }
            .sorted {
                let lhs = referenceData.soilComponent(id: $0.componentID)?.name ?? ""
                let rhs = referenceData.soilComponent(id: $1.componentID)?.name ?? ""
                return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
            }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if !prepHintTasks.isEmpty {
                SeasonalPrepHintBanner(tasks: prepHintTasks)
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.bottom, FaloSpacing.small)
            }
            if soilStock.items.isEmpty {
                ContentUnavailableView(
                    "Soil Stock is empty.",
                    systemImage: "square.stack.3d.up",
                    description: Text("Add the substrate materials you currently keep.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if rows.isEmpty {
                ContentUnavailableView(
                    "No Matching Stock",
                    systemImage: "line.3.horizontal.decrease.circle",
                    description: Text("Try a different search or filter.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(rows) { item in
                            SoilStockListRow(
                                item: item,
                                name: referenceData.soilComponent(id: item.componentID)?.name ?? "Unknown material",
                                imageService: imageService
                            )
                            .padding(FaloSpacing.small)
                            .background(
                                item.id == appState.selectedSoilStockID ? BonsaiWorldColors.accentSubtle : Color.clear,
                                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                            )
                            .overlay(alignment: .bottom) {
                                if item.id != rows.last?.id {
                                    Rectangle()
                                        .fill(BonsaiWorldColors.border.opacity(0.55))
                                        .frame(height: 1)
                                        .padding(.leading, FaloSpacing.small)
                                }
                            }
                            .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                            .onTapGesture { appState.selectedSoilStockID = item.id }
                        }
                    }
                    .padding(.horizontal, FaloSpacing.small)
                    .padding(.top, FaloSpacing.small)
                    .padding(.bottom, FaloSpacing.medium)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
                .padding(.horizontal, FaloSpacing.medium)
                .padding(.bottom, FaloSpacing.medium)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            HStack {
                TextField("Search", text: $search)
                    .textFieldStyle(.roundedBorder)
                Picker("Status", selection: $filter) {
                    ForEach(SoilStockListFilter.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 120)
            }
            Picker("Grain size", selection: $grainFilter) {
                Text("Any grain size").tag(Optional<SoilGrainSizeBand>.none)
                ForEach(SoilGrainSizeBand.allCases) { band in
                    Text(band.title).tag(Optional(band))
                }
            }
            .labelsHidden()
        }
        .padding(FaloSpacing.medium)
    }
}

struct SoilStockListRow: View {
    let item: SoilStockItem
    let name: String
    let imageService: ImageService

    var body: some View {
        HStack(spacing: FaloSpacing.medium) {
            TreeListThumbnail(
                imageID: item.listImageID,
                imageService: imageService,
                placeholderSystemImage: "square.stack.3d.up.fill"
            )

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(name)
                        .font(FaloCardTypography.fieldValue)
                    Spacer()
                    Text(item.stockStatusTitle)
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Status \(item.stockStatusTitle)")
                }
                Text("\(item.grainSize.displayTitle) · \(SoilVolumeFormat.bags(item.bagCount)) bags · \(SoilVolumeFormat.liters(item.estimatedVolumeLiters)) estimated")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                if item.isLowStock {
                    Text("Low stock · min \(SoilVolumeFormat.liters(item.minimumStockLiters))")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }
}
