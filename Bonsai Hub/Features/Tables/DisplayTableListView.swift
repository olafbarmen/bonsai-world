//
//  DisplayTableListView.swift
//  Bonsai World
//
//  Inventory → Tables browser (exhibition / display tables).
//

import SwiftUI

enum DisplayTableListFilter: String, CaseIterable, Identifiable {
    case active
    case available
    case inUse
    case sold
    case broken
    case retired
    case all

    var id: Self { self }

    var title: String {
        switch self {
        case .active: "Active"
        case .available: "Available"
        case .inUse: "In Use"
        case .sold: "Sold"
        case .broken: "Broken"
        case .retired: "Retired"
        case .all: "All"
        }
    }

    func matches(_ status: DisplayTableStatus) -> Bool {
        switch self {
        case .active: status == .available || status == .inUse
        case .available: status == .available
        case .inUse: status == .inUse
        case .sold: status == .sold
        case .broken: status == .broken
        case .retired: status == .retired
        case .all: true
        }
    }
}

struct DisplayTableListView: View {
    @Environment(AppState.self) private var appState
    @Environment(AppSettings.self) private var appSettings
    @Environment(DisplayTableService.self) private var displayTableService
    @Environment(TreeService.self) private var treeService
    @Environment(ImageService.self) private var imageService

    @State private var filter: DisplayTableListFilter = .active

    private var tables: [DisplayTable] {
        displayTableService.tables
            .filter { filter.matches($0.status) }
            .sorted {
                displayName(for: $0).localizedCaseInsensitiveCompare(displayName(for: $1)) == .orderedAscending
            }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if tables.isEmpty {
                ContentUnavailableView(
                    "No Tables",
                    systemImage: "table.furniture",
                    description: Text("Use Context Tools → Add Table to add one.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(tables) { table in
                            tableRow(table, showsDivider: table.id != tables.last?.id)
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
        .bonsaiWorkspaceNavigationTitle("Tables")
        .onAppear { reconcileSelection() }
        .onChange(of: filter) { _, _ in reconcileSelection() }
        .onChange(of: displayTableService.tables.map(\.id)) { _, _ in reconcileSelection() }
        .onChange(of: displayTableService.tables.map(\.status)) { _, _ in reconcileSelection() }
    }

    private func reconcileSelection() {
        if let selected = appState.selectedDisplayTableID,
           tables.contains(where: { $0.id == selected }) {
            return
        }
        appState.selectedDisplayTableID = nil
    }

    private func tableRow(_ table: DisplayTable, showsDivider: Bool) -> some View {
        let selected = table.id == appState.selectedDisplayTableID
        return DisplayTableListRow(
            table: table,
            displayName: displayName(for: table),
            linkedTreeName: table.linkedTreeID.flatMap { treeService.getTree(id: $0) }
                .map(TreePresentation.registryLabel(for:)),
            sizeText: sizeSummary(for: table),
            imageService: imageService
        )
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
        .onTapGesture {
            appState.selectedDisplayTableID = table.id
        }
    }

    private var header: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                Picker("Filter", selection: $filter) {
                    ForEach(DisplayTableListFilter.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize(horizontal: true, vertical: false)
                .frame(minWidth: geo.size.width, alignment: .leading)
            }
            .scrollIndicators(.automatic, axes: .horizontal)
        }
        .frame(height: 24)
        .padding(FaloSpacing.medium)
    }

    private func displayName(for table: DisplayTable) -> String {
        let trimmed = table.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let type = table.tableType.trimmingCharacters(in: .whitespacesAndNewlines)
        if !type.isEmpty { return type }
        return "Untitled Table"
    }

    private func sizeSummary(for table: DisplayTable) -> String {
        let system = appSettings.measurementSystem
        let segments: [(String, Int?, MeasurementDimension)] = [
            ("L", table.lengthMillimetres, .potLength),
            ("W", table.widthMillimetres, .potWidth),
            ("H", table.heightMillimetres, .potHeight)
        ]
        let formatted = segments.compactMap { label, millimetres, dimension -> String? in
            guard millimetres != nil else { return nil }
            let value = MeasurementService.string(millimetres: millimetres, dimension: dimension, system: system, empty: "")
            guard !value.isEmpty else { return nil }
            return "\(label) \(value)"
        }
        return formatted.joined(separator: " · ")
    }
}

private struct DisplayTableListRow: View {
    let table: DisplayTable
    let displayName: String
    let linkedTreeName: String?
    let sizeText: String
    let imageService: ImageService

    var body: some View {
        HStack(spacing: FaloSpacing.medium) {
            TreeListThumbnail(
                imageID: table.listImageID,
                imageService: imageService,
                placeholderSystemImage: "table.furniture"
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(FaloTypography.body)
                HStack(spacing: FaloSpacing.xSmall) {
                    if !table.tableType.isEmpty {
                        Text(table.tableType)
                    }
                    if !table.woodSpecies.isEmpty {
                        if !table.tableType.isEmpty { Text("·") }
                        Text(table.woodSpecies)
                    }
                    if !table.maker.isEmpty {
                        if !table.tableType.isEmpty || !table.woodSpecies.isEmpty { Text("·") }
                        Text(table.maker)
                    }
                }
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)
                if !sizeText.isEmpty {
                    Text(sizeText)
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 2) {
                Text(table.status.title)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                if let linkedTreeName {
                    Text(linkedTreeName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }
}
