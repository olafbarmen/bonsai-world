//
//  InventoryStockListView.swift
//  Bonsai World
//
//  Inventory stock list column (Pots pattern / CG1) — detail is ContentView detailColumn.
//

import SwiftUI

struct InventoryStockListView: View {
    let kind: InventoryStockKind

    @Environment(AppState.self) private var appState
    @Environment(InventoryStockService.self) private var inventoryStock
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService
    @Environment(SeasonalPrepService.self) private var seasonalPrep

    @State private var search = ""
    @State private var showLowOnly = false

    private var prepHintTasks: [CareTask] {
        seasonalPrep.pendingPrepTasks().filter { task in
            guard let prep = task.libraryInventoryKind else { return false }
            return SeasonalPrepNavigation.inventoryKinds(for: prep).contains(kind)
        }
    }

    private var rows: [InventoryStockItem] {
        inventoryStock.items(for: kind)
            .filter { !showLowOnly || $0.isLowStock }
            .filter { item in
                let needle = search.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !needle.isEmpty else { return true }
                let title = displayName(for: item)
                return title.localizedCaseInsensitiveContains(needle)
                    || item.brand.localizedCaseInsensitiveContains(needle)
                    || item.supplier.localizedCaseInsensitiveContains(needle)
            }
            .sorted {
                displayName(for: $0).localizedCaseInsensitiveCompare(displayName(for: $1)) == .orderedAscending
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
            if inventoryStock.items(for: kind).isEmpty {
                ContentUnavailableView(
                    kind.emptyListTitle,
                    systemImage: kind.systemImage,
                    description: Text(kind.emptyListDescription)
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
                compactList
            }
        }
        .bonsaiWorkspaceNavigationTitle(
            kind.title,
            helpMessage: "Supplies on hand. Open an item for quantity and notes. Context Tools has New Item and Edit."
        )
        .onAppear { reconcileSelection() }
        .onChange(of: kind) { _, _ in reconcileSelection() }
        .onChange(of: inventoryStock.items.map(\.id)) { _, _ in reconcileSelection() }
    }

    private var compactList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(rows) { item in
                    InventoryStockListRow(
                        item: item,
                        name: displayName(for: item),
                        imageService: imageService,
                        placeholderSystemImage: kind.systemImage
                    )
                    .padding(FaloSpacing.small)
                    .background(
                        item.id == appState.selectedInventoryStockID ? BonsaiWorldColors.accentSubtle : Color.clear,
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
                    .onTapGesture { appState.selectedInventoryStockID = item.id }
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

    private var header: some View {
        HStack {
            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
            Toggle("Low stock", isOn: $showLowOnly)
                .toggleStyle(.checkbox)
        }
        .padding(FaloSpacing.medium)
    }

    private func reconcileSelection() {
        if let selected = appState.selectedInventoryStockID,
           let item = inventoryStock.item(id: selected),
           item.kind == kind {
            return
        }
        appState.selectedInventoryStockID = nil
    }

    private func displayName(for item: InventoryStockItem) -> String {
        InventoryStockPresentation.title(for: item, referenceData: referenceData)
    }
}
