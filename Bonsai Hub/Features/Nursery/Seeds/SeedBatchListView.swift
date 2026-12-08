//
//  SeedBatchListView.swift
//  Bonsai World
//
//  Seeds batch list — Table layout matching Garden → Trees (inset, warm zebra).
//  Single-click selects; double-click opens a window.
//

import SwiftUI

enum SeedBatchListScope: Hashable, Sendable {
    case active
    case all
}

struct SeedBatchListView: View {
    var scope: SeedBatchListScope = .active

    @Environment(AppState.self) private var appState
    @Environment(SeedBatchService.self) private var seedBatchService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService

    private var activeRows: [SeedBatchListRow] {
        seedBatchService.activeBatches.map(makeRow)
    }

    private var archivedRows: [SeedBatchListRow] {
        seedBatchService.batches.filter { !$0.stage.isActive }.map(makeRow)
    }

    private var allActiveSorted: [SeedBatchListRow] { sorted(activeRows) }
    private var allArchivedSorted: [SeedBatchListRow] { sorted(archivedRows) }

    var body: some View {
        Group {
            if seedBatchService.batches.isEmpty {
                ContentUnavailableView(
                    "No Seed Batches",
                    systemImage: "leaf.circle",
                    description: Text("Use Context Tools → New Seed Batch to start one.")
                )
            } else if scope == .active, activeRows.isEmpty {
                ContentUnavailableView(
                    "No Active Batches",
                    systemImage: "leaf.circle",
                    description: Text("Create a batch or open Overview for completed ones.")
                )
            } else {
                listScroll
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .onAppear { adoptSelection() }
    }

    private var listScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.xxLarge) {
                listBlock(
                    title: scope == .active ? "Active Batches" : "Active Batches",
                    rows: allActiveSorted,
                    emptyMessage: scope == .all ? "No active batches." : nil
                )
                if scope == .all, !archivedRows.isEmpty {
                    listBlock(
                        title: "Completed & Archived",
                        rows: allArchivedSorted,
                        emptyMessage: nil
                    )
                }
            }
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .faloScrollSurface()
    }

    @ViewBuilder
    private func listBlock(
        title: String,
        rows: [SeedBatchListRow],
        emptyMessage: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(title)
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, FaloSpacing.medium)
                .accessibilityAddTraits(.isHeader)

            if rows.isEmpty, let emptyMessage {
                Text(emptyMessage)
                    .font(FaloTypography.body)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, FaloSpacing.medium)
            } else if !rows.isEmpty {
                compactRows(rows)
            }
        }
    }

    private func compactRows(_ rows: [SeedBatchListRow]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(rows) { row in
                compactRow(row, showsDivider: row.id != rows.last?.id)
            }
        }
        .padding(.horizontal, FaloSpacing.small)
        .padding(.top, FaloSpacing.small)
        .padding(.bottom, FaloSpacing.small)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
        .padding(.leading, FaloSpacing.medium)
        .padding(.trailing, FaloSpacing.medium)
    }

    private func compactRow(_ row: SeedBatchListRow, showsDivider: Bool) -> some View {
        let selected = row.id == appState.selectedSeedBatchID
        return HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(
                imageID: row.imageID,
                imageService: imageService,
                width: 64,
                height: 80,
                placeholderSystemImage: "leaf.fill"
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(row.displayTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(row.batchCode)
                    .font(.system(size: 13))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(row.stageTitle).lineLimit(1)
                    Text("·")
                    Text("\(row.viableCount) viable").lineLimit(1)
                    if !row.locationName.isEmpty {
                        Text("·")
                        Text(row.locationName).lineLimit(1)
                    }
                }
                .font(.system(size: 12))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            }
            Spacer(minLength: 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(FaloSpacing.small)
        .background(
            selected ? BonsaiWorldColors.accentSubtle : Color.clear,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle()
                    .fill(BonsaiWorldColors.border.opacity(0.55))
                    .frame(height: 1)
                    .padding(.leading, FaloSpacing.small)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .onTapGesture(count: 2) { openBatchWindow(batchID: row.id) }
        .onTapGesture(count: 1) { appState.selectedSeedBatchID = row.id }
        .contextMenu {
            Button("Open") { openBatchWindow(batchID: row.id) }
        }
    }

    private func sorted(_ rows: [SeedBatchListRow]) -> [SeedBatchListRow] {
        rows.sorted {
            $0.displayTitle.localizedStandardCompare($1.displayTitle) == .orderedAscending
        }
    }

    private func makeRow(_ batch: SeedBatch) -> SeedBatchListRow {
        let location: String = {
            guard let locationID = batch.locationID,
                  let loc = referenceData.location(id: locationID) else { return "" }
            return loc.name
        }()
        return SeedBatchListRow(
            id: batch.id,
            displayTitle: SeedBatchPresentation.title(for: batch),
            batchCode: batch.batchCode,
            stageTitle: batch.stage.title,
            viableCount: batch.viableSeedCount,
            sownCount: batch.sownSeedCount,
            locationName: location,
            imageID: batch.primaryImageID ?? batch.imageIDs.last
        )
    }

    private func adoptSelection() {
        if let id = appState.selectedSeedBatchID, seedBatchService.batch(id: id) != nil { return }
        let first = allActiveSorted.first?.id ?? (scope == .all ? allArchivedSorted.first?.id : nil)
        appState.selectedSeedBatchID = first
    }

    private func openBatchWindow(batchID: UUID) {
        appState.openSeedBatchInPlace(batchID: batchID)
    }
}

private struct SeedBatchListRow: Identifiable, Sendable {
    var id: UUID
    var displayTitle: String
    var batchCode: String
    var stageTitle: String
    var viableCount: Int
    var sownCount: Int
    var locationName: String
    var imageID: UUID?
}
