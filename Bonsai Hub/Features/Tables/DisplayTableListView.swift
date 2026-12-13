//
//  DisplayTableListView.swift
//  Bonsai World
//
//  Inventory → Tables browser — Display and Work sections.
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
    @State private var isDisplayExpanded = true
    @State private var isWorkExpanded = true

    private var filteredTables: [DisplayTable] {
        displayTableService.tables
            .filter { filter.matches($0.status) }
            .sorted {
                displayName(for: $0).localizedCaseInsensitiveCompare(displayName(for: $1)) == .orderedAscending
            }
    }

    private var displayTables: [DisplayTable] {
        filteredTables.filter { $0.role == .display }
    }

    private var workTables: [DisplayTable] {
        filteredTables.filter { $0.role == .work }
    }

    private var hasAnyTable: Bool {
        !displayTables.isEmpty || !workTables.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            if !hasAnyTable {
                ContentUnavailableView(
                    "No Tables",
                    systemImage: "table.furniture",
                    description: Text("Use Context Tools → Add Table to add one.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: FaloSpacing.large) {
                        if !displayTables.isEmpty {
                            sectionBlock(
                                title: "Display",
                                isExpanded: $isDisplayExpanded,
                                tables: displayTables
                            )
                        }
                        if !workTables.isEmpty {
                            sectionBlock(
                                title: "Work",
                                isExpanded: $isWorkExpanded,
                                tables: workTables
                            )
                        }
                    }
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.bottom, FaloSpacing.medium)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .bonsaiWorkspaceNavigationTitle("Tables")
        .onAppear {
            expandSectionIfNeeded(for: appState.selectedDisplayTableID)
            reconcileSelection()
        }
        .onChange(of: filter) { _, _ in reconcileSelection() }
        .onChange(of: displayTableService.tables.map(\.id)) { _, _ in reconcileSelection() }
        .onChange(of: displayTableService.tables.map(\.status)) { _, _ in reconcileSelection() }
        .onChange(of: appState.selectedDisplayTableID) { _, newValue in
            expandSectionIfNeeded(for: newValue)
        }
    }

    private func sectionBlock(
        title: String,
        isExpanded: Binding<Bool>,
        tables: [DisplayTable]
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    isExpanded.wrappedValue.toggle()
                }
            } label: {
                HStack(spacing: FaloSpacing.xSmall) {
                    Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .frame(width: 12)
                    Text(title)
                        .font(FaloTypography.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text("\(tables.count)")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded.wrappedValue {
                VStack(spacing: 0) {
                    ForEach(tables) { table in
                        tableRow(table, showsDivider: table.id != tables.last?.id)
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.small)
                .background(
                    BonsaiWorldColors.raisedSurface,
                    in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                )
            }
        }
    }

    private func expandSectionIfNeeded(for id: UUID?) {
        guard let id,
              let table = displayTableService.getDisplayTable(id: id)
        else { return }
        switch table.role {
        case .display: isDisplayExpanded = true
        case .work: isWorkExpanded = true
        }
    }

    private func reconcileSelection() {
        if let selected = appState.selectedDisplayTableID,
           filteredTables.contains(where: { $0.id == selected }) {
            return
        }
        appState.selectedDisplayTableID = nil
    }

    private func tableRow(_ table: DisplayTable, showsDivider: Bool) -> some View {
        let selected = table.id == appState.selectedDisplayTableID
        return DisplayTableListRow(
            table: table,
            displayName: displayName(for: table),
            subtitleParts: subtitleParts(for: table),
            linkedTreeName: table.role == .display
                ? table.linkedTreeID.flatMap { treeService.getTree(id: $0) }
                    .map(TreePresentation.registryLabel(for:))
                : nil,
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
        if table.role == .work {
            return table.workKind.title
        }
        let type = table.tableType.trimmingCharacters(in: .whitespacesAndNewlines)
        if !type.isEmpty { return type }
        return "Untitled Table"
    }

    private func subtitleParts(for table: DisplayTable) -> [String] {
        if table.role == .work {
            var parts = [table.workKind.title]
            if let kg = table.capacityKilograms {
                parts.append("\(kg) kg")
            }
            if table.heightAdjustable {
                parts.append("Height adjustable")
            }
            if !table.maker.isEmpty {
                parts.append(table.maker)
            }
            if let price = valueLine(for: table) {
                parts.append(price)
            }
            return parts
        }
        var parts: [String] = []
        if !table.tableType.isEmpty { parts.append(table.tableType) }
        if !table.woodSpecies.isEmpty { parts.append(table.woodSpecies) }
        if !table.maker.isEmpty { parts.append(table.maker) }
        if let price = valueLine(for: table) {
            parts.append(price)
        }
        return parts
    }

    private func valueLine(for table: DisplayTable) -> String? {
        let amount = table.currentValue ?? table.purchasePrice
        let text = CurrencyFormatting.string(amount, currency: appSettings.currency, empty: "")
        return text.isEmpty ? nil : text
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
    let subtitleParts: [String]
    let linkedTreeName: String?
    let sizeText: String
    let imageService: ImageService

    var body: some View {
        HStack(spacing: FaloSpacing.medium) {
            TreeListThumbnail(
                imageID: table.listImageID,
                imageService: imageService,
                placeholderSystemImage: table.role == .work ? "wrench.and.screwdriver" : "table.furniture"
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(displayName)
                    .font(FaloTypography.body)
                if !subtitleParts.isEmpty {
                    Text(subtitleParts.joined(separator: " · "))
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                }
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
