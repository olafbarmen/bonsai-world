//
//  NurseryVegetativeListView.swift
//  Bonsai World
//
//  Cuttings / Air Layers / Grafting — Table list matching Garden → Trees
//  (inset, warm zebra). Single-click selects; double-click opens a window.
//

import SwiftUI

struct NurseryVegetativeListView: View {
    let kind: NurseryPropagationKind

    @Environment(AppState.self) private var appState
    @Environment(NurseryPropagationService.self) private var service
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService

    private var selectedProjectID: UUID? {
        appState.selectedNurseryPropagationProjectID(for: kind)
    }

    private var activeRows: [NurseryVegetativeListRow] {
        service.activeProjects(kind: kind).map(makeRow)
    }

    private var archivedRows: [NurseryVegetativeListRow] {
        service.projects(kind: kind).filter { !$0.isActive }.map(makeRow)
    }

    private var sortedActiveRows: [NurseryVegetativeListRow] {
        sorted(activeRows)
    }

    private var sortedArchivedRows: [NurseryVegetativeListRow] {
        sorted(archivedRows)
    }

    var body: some View {
        Group {
            if activeRows.isEmpty && archivedRows.isEmpty {
                ContentUnavailableView(
                    "No \(kind.title)",
                    systemImage: kind.systemImage,
                    description: Text("Use Context Tools → New \(kind.singularTitle) to start one.")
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
                    title: "Active \(kind.title)",
                    rows: sortedActiveRows,
                    emptyMessage: "No active \(kind.title.lowercased())."
                )
                if !archivedRows.isEmpty {
                    listBlock(
                        title: "Completed & Archived",
                        rows: sortedArchivedRows,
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
        rows: [NurseryVegetativeListRow],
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

    private func compactRows(_ rows: [NurseryVegetativeListRow]) -> some View {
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

    private func compactRow(_ row: NurseryVegetativeListRow, showsDivider: Bool) -> some View {
        let selected = row.id == selectedProjectID
        return HStack(alignment: .center, spacing: FaloSpacing.small) {
            TreeListThumbnail(
                imageID: row.imageID,
                imageService: imageService,
                width: 64,
                height: 80,
                placeholderSystemImage: kind.systemImage
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(row.botanicalName.isEmpty ? row.projectCode : row.botanicalName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                Text(row.projectCode)
                    .font(.system(size: 13))
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if !row.parentName.isEmpty {
                        Text(row.parentName).lineLimit(1)
                        Text("·")
                    }
                    Text(row.stageTitle).lineLimit(1)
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
        .onTapGesture(count: 2) { openProjectWindow(projectID: row.id) }
        .onTapGesture(count: 1) {
            appState.setSelectedNurseryPropagationProjectID(row.id, for: kind)
        }
        .contextMenu {
            Button("Open") { openProjectWindow(projectID: row.id) }
        }
    }

    private func sorted(_ rows: [NurseryVegetativeListRow]) -> [NurseryVegetativeListRow] {
        rows.sorted {
            $0.botanicalName.localizedStandardCompare($1.botanicalName) == .orderedAscending
        }
    }

    private func makeRow(_ project: NurseryPropagationProject) -> NurseryVegetativeListRow {
        let parent: String = {
            guard let parentID = project.parentTreeID,
                  let tree = treeService.getTree(id: parentID) else { return "" }
            return tree.bonsaiName.isEmpty ? tree.botanicalName : tree.bonsaiName
        }()
        let location: String = {
            guard let locationID = project.locationID,
                  let loc = referenceData.location(id: locationID) else { return "" }
            return loc.name
        }()
        return NurseryVegetativeListRow(
            id: project.id,
            botanicalName: project.botanicalName,
            projectCode: project.projectCode,
            parentName: parent,
            stageTitle: project.stage.title(for: kind),
            quantity: project.quantity,
            locationName: location,
            imageID: project.imageIDs.last
        )
    }

    private func adoptSelection() {
        if let id = selectedProjectID, service.project(id: id) != nil { return }
        let first = sortedActiveRows.first?.id ?? sortedArchivedRows.first?.id
        appState.setSelectedNurseryPropagationProjectID(first, for: kind)
    }

    private func openProjectWindow(projectID: UUID) {
        appState.openNurseryProjectInPlace(projectID: projectID, kind: kind)
    }
}

private struct NurseryVegetativeListRow: Identifiable, Sendable {
    var id: UUID
    var botanicalName: String
    var projectCode: String
    var parentName: String
    var stageTitle: String
    var quantity: Int
    var locationName: String
    var imageID: UUID?
}
