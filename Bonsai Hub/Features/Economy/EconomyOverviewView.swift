//
//  EconomyOverviewView.swift
//  Bonsai World
//
//  Mac Economy — collapsible sections (totals when closed) and a bottom
//  accounts strip: Money spent, Holdings, Income.
//

import SwiftUI

private enum EconomyTreeSort: String, CaseIterable, Identifiable {
    case species
    case name
    case purchase
    case current

    var id: Self { self }

    var title: String {
        switch self {
        case .species: "Species"
        case .name: "Name"
        case .purchase: "Purchase"
        case .current: "Current"
        }
    }
}

struct EconomyOverviewView: View {
    @Environment(TreeService.self) private var treeService
    @Environment(PotService.self) private var potService
    @Environment(InventoryStockService.self) private var inventoryStock
    @Environment(EconomyLedgerService.self) private var ledger
    @Environment(AppSettings.self) private var appSettings
    @Environment(AppState.self) private var appState

    @State private var treeSort: EconomyTreeSort = .species
    @State private var treesExpanded = false
    @State private var potsExpanded = false
    @State private var inventoryExpanded = false
    @State private var salesExpanded = false
    @State private var otherExpanded = false
    @State private var educationExpanded = false
    @State private var servicesExpanded = false

    @State private var editorKind: EconomyLedgerKind?
    @State private var editingEntry: EconomyLedgerEntry?
    @State private var confirmDeleteID: UUID?

    private var inCareTrees: [Tree] { treeService.treesInCare }

    private var soldTrees: [Tree] {
        treeService.trees
            .filter { !$0.isInCare && $0.disposalPrice != nil }
            .sorted { ($0.disposalDate ?? .distantPast) > ($1.disposalDate ?? .distantPast) }
    }

    private var ownedPots: [Pot] { potService.pots.filter(\.isEconomyAsset) }

    private var sortedTrees: [Tree] {
        switch treeSort {
        case .species:
            inCareTrees.sorted {
                let lhs = $0.botanicalName.isEmpty ? "—" : $0.botanicalName
                let rhs = $1.botanicalName.isEmpty ? "—" : $1.botanicalName
                let species = lhs.localizedStandardCompare(rhs)
                if species != .orderedSame { return species == .orderedAscending }
                return $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending
            }
        case .name:
            inCareTrees.sorted {
                $0.bonsaiName.localizedStandardCompare($1.bonsaiName) == .orderedAscending
            }
        case .purchase:
            inCareTrees.sorted {
                ($0.economyPurchasePrice ?? -1) > ($1.economyPurchasePrice ?? -1)
            }
        case .current:
            inCareTrees.sorted {
                ($0.economyCurrentValue ?? -1) > ($1.economyCurrentValue ?? -1)
            }
        }
    }

    private var treePurchaseTotal: Decimal {
        inCareTrees.compactMap(\.economyPurchasePrice).reduce(0, +)
    }

    private var treeCurrentTotal: Decimal {
        inCareTrees.compactMap(\.economyCurrentValue).reduce(0, +)
    }

    private var potPurchaseTotal: Decimal {
        ownedPots.compactMap(\.economyPurchasePrice).reduce(0, +)
    }

    private var potCurrentTotal: Decimal {
        ownedPots.compactMap(\.economyCurrentValue).reduce(0, +)
    }

    private var inventoryTotal: Decimal {
        inventoryStock.items.compactMap { item -> Decimal? in
            guard let value = item.stockValue else { return nil }
            return Decimal(value)
        }.reduce(0, +)
    }

    private var otherAssets: [EconomyLedgerEntry] { ledger.entries(kind: .otherAsset) }
    private var educationEntries: [EconomyLedgerEntry] { ledger.entries(kind: .education) }

    private var otherPurchaseTotal: Decimal {
        otherAssets.compactMap(\.economyPurchasePrice).reduce(0, +)
    }

    private var otherCurrentTotal: Decimal {
        otherAssets.compactMap(\.economyCurrentValue).reduce(0, +)
    }

    private var educationTotal: Decimal {
        educationEntries.compactMap(\.amount).reduce(0, +)
    }

    private var salesTotal: Decimal {
        soldTrees.compactMap(\.disposalPrice).reduce(0, +)
    }

    /// Cash paid for what you still own + education (not sales).
    private var moneySpent: Decimal {
        treePurchaseTotal + potPurchaseTotal + inventoryTotal + otherPurchaseTotal + educationTotal
    }

    /// Current worth of what you still own.
    private var holdings: Decimal {
        treeCurrentTotal + potCurrentTotal + inventoryTotal + otherCurrentTotal
    }

    /// Cash received (sold trees; services later).
    private var income: Decimal { salesTotal }

    /// What you own now vs what those assets cost (excludes education).
    private var unrealizedChange: Decimal {
        let assetCost = treePurchaseTotal + potPurchaseTotal + inventoryTotal + otherPurchaseTotal
        return holdings - assetCost
    }

    /// Simple overall picture: holdings + income − everything spent.
    private var overallPosition: Decimal {
        holdings + income - moneySpent
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                economyColumnHeaderBar
                treesCard
                potsCard
                inventoryCard
                salesCard
                otherAssetsCard
                educationCard
                servicesCard
                accountsCard
            }
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.xLarge)
            .frame(maxWidth: 960, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BonsaiWorldColors.canvas)
        .bonsaiWorkspaceNavigationTitle("Economy")
        .sheet(item: $editorKind) { kind in
            EconomyLedgerEditorSheet(
                kind: kind,
                entry: editingEntry,
                onSave: { entry in
                    _ = try? ledger.upsert(entry)
                    editingEntry = nil
                    editorKind = nil
                },
                onCancel: {
                    editingEntry = nil
                    editorKind = nil
                }
            )
        }
        .confirmationDialog(
            "Delete this entry?",
            isPresented: Binding(
                get: { confirmDeleteID != nil },
                set: { if !$0 { confirmDeleteID = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = confirmDeleteID {
                    try? ledger.delete(id: id)
                }
                confirmDeleteID = nil
            }
            Button("Cancel", role: .cancel) { confirmDeleteID = nil }
        }
    }

    // MARK: - Trees

    private var treesCard: some View {
        collapsibleCard(
            title: "Trees in care",
            isExpanded: $treesExpanded,
            purchase: treePurchaseTotal,
            current: treeCurrentTotal
        ) {
            HStack {
                Text("\(inCareTrees.count) trees")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                Spacer()
                Picker("Sort", selection: $treeSort) {
                    ForEach(EconomyTreeSort.allCases) { sort in
                        Text(sort.title).tag(sort)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 120)
            }

            if sortedTrees.isEmpty {
                emptyLine("No trees in care.")
            } else {
                headerRow(["Name", "Species", "Purchase", "Current"])
                ForEach(sortedTrees) { tree in
                    Button {
                        appState.showTreeFromMap(treeID: tree.id)
                    } label: {
                        dataRow([
                            tree.bonsaiName,
                            tree.botanicalName.isEmpty ? "—" : tree.botanicalName,
                            moneyOptional(tree.economyPurchasePrice),
                            moneyOptional(tree.economyCurrentValue)
                        ])
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Pots

    private var potsCard: some View {
        collapsibleCard(
            title: "Pots",
            isExpanded: $potsExpanded,
            purchase: potPurchaseTotal,
            current: potCurrentTotal
        ) {
            Text("\(ownedPots.count) owned")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            if ownedPots.isEmpty {
                emptyLine("No owned pots with prices yet.")
            } else {
                headerRow(["Name", "Status", "Purchase", "Current"])
                ForEach(ownedPots.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) { pot in
                    dataRow([
                        pot.name.isEmpty ? "Untitled pot" : pot.name,
                        pot.status.title,
                        moneyOptional(pot.economyPurchasePrice),
                        moneyOptional(pot.economyCurrentValue)
                    ])
                }
            }
        }
    }

    // MARK: - Inventory

    private var inventoryCard: some View {
        collapsibleCard(
            title: "Inventory",
            isExpanded: $inventoryExpanded,
            purchase: inventoryTotal,
            current: inventoryTotal
        ) {
            let priced = inventoryStock.items.filter { $0.stockValue != nil }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            if priced.isEmpty {
                emptyLine("Set unit prices on Tools and other stock in Inventory.")
            } else {
                headerRow(["Item", "Kind", "Qty", "Value"])
                ForEach(priced) { item in
                    dataRow([
                        item.name.isEmpty ? "Untitled" : item.name,
                        item.kind.title,
                        item.quantitySummary,
                        moneyOptional(item.stockValue.map { Decimal($0) })
                    ])
                }
            }
        }
    }

    // MARK: - Sales

    private var salesCard: some View {
        // Income sits in the Current value column (cash in).
        collapsibleCard(
            title: "Sold trees",
            isExpanded: $salesExpanded,
            purchase: nil,
            current: salesTotal
        ) {
            Text("\(soldTrees.count) with a sale price")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            if soldTrees.isEmpty {
                emptyLine("Disposal Price on a sold tree shows here.")
            } else {
                headerRow(["Name", "Date", "Buyer", "Income"])
                ForEach(soldTrees) { tree in
                    Button {
                        appState.showTreeFromMap(treeID: tree.id)
                    } label: {
                        dataRow([
                            tree.bonsaiName,
                            tree.disposalDate.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "—",
                            tree.disposalPartyName.isEmpty ? "—" : tree.disposalPartyName,
                            moneyOptional(tree.disposalPrice)
                        ])
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Other assets

    private var otherAssetsCard: some View {
        collapsibleCard(
            title: "Other assets",
            isExpanded: $otherExpanded,
            purchase: otherPurchaseTotal,
            current: otherCurrentTotal,
            trailing: {
                Button("Add") {
                    editingEntry = nil
                    editorKind = .otherAsset
                }
                .buttonStyle(.bordered)
            }
        ) {
            if otherAssets.isEmpty {
                emptyLine("Add benches, books, or gear with purchase and current value.")
            } else {
                headerRow(["Name", "Purchase", "Current", ""])
                ForEach(otherAssets) { entry in
                    HStack(spacing: FaloSpacing.small) {
                        dataRow([
                            entry.title,
                            moneyOptional(entry.economyPurchasePrice),
                            moneyOptional(entry.economyCurrentValue),
                            ""
                        ])
                        Button("Edit") {
                            editingEntry = entry
                            editorKind = .otherAsset
                        }
                        .buttonStyle(.borderless)
                        Button("Delete", role: .destructive) {
                            confirmDeleteID = entry.id
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    // MARK: - Education

    private var educationCard: some View {
        // Spent sits in the Cost column (cash out).
        collapsibleCard(
            title: "Education / Courses",
            isExpanded: $educationExpanded,
            purchase: educationTotal,
            current: nil,
            trailing: {
                Button("Add") {
                    editingEntry = nil
                    editorKind = .education
                }
                .buttonStyle(.bordered)
            }
        ) {
            if educationEntries.isEmpty {
                emptyLine("Workshops, courses, books, and mentoring go here.")
            } else {
                headerRow(["Name", "Date", "Spent", ""])
                ForEach(educationEntries) { entry in
                    HStack(spacing: FaloSpacing.small) {
                        dataRow([
                            entry.title,
                            entry.date.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "—",
                            moneyOptional(entry.amount),
                            ""
                        ])
                        Button("Edit") {
                            editingEntry = entry
                            editorKind = .education
                        }
                        .buttonStyle(.borderless)
                        Button("Delete", role: .destructive) {
                            confirmDeleteID = entry.id
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    // MARK: - Services stub

    private var servicesCard: some View {
        collapsibleCard(
            title: "Services income",
            isExpanded: $servicesExpanded,
            purchase: nil,
            current: 0
        ) {
            emptyLine("Later: income from courses you teach and maintenance work for others.")
        }
    }

    // MARK: - Accounts (bottom)

    private var accountsCard: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("Accounts")
                .font(FaloTypography.sectionHeading)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            Text("Simple books for the collection — cash out, what you hold, cash in.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            accountsLine(
                title: "Money spent",
                detail: "Trees, pots, inventory, other assets, education",
                value: moneySpent
            )
            accountsLine(
                title: "Holdings",
                detail: "Current value of trees, pots, inventory, other assets",
                value: holdings
            )
            accountsLine(
                title: "Income",
                detail: "Sold trees (services later)",
                value: income
            )

            Divider().opacity(0.35)

            accountsLine(
                title: "Unrealized change",
                detail: "Holdings minus what those assets cost",
                value: unrealizedChange,
                emphasize: true
            )
            accountsLine(
                title: "Overall position",
                detail: "Holdings + income − money spent",
                value: overallPosition,
                emphasize: true
            )
        }
        .padding(FaloSpacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .faloRaisedSurface(fillOpacity: 0.7)
    }

    private func accountsLine(
        title: String,
        detail: String,
        value: Decimal,
        emphasize: Bool = false
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(emphasize ? FaloTypography.body.weight(.semibold) : FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(detail)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: FaloSpacing.small)
            Text(money(value))
                .font(emphasize ? FaloTypography.sectionHeading : FaloTypography.body)
                .monospacedDigit()
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
    }

    // MARK: - Collapsible chrome

    /// Fixed columns so Cost / Current value line up even when a row has an Add button.
    private enum CollapsedColumns {
        static let amount: CGFloat = 148
        static let trailing: CGFloat = 56
        static let gap: CGFloat = FaloSpacing.small
        static let costHeader = "Cost"
        static let currentHeader = "Current value"
    }

    /// One shared header above every section — AV1.
    private var economyColumnHeaderBar: some View {
        HStack(alignment: .bottom, spacing: CollapsedColumns.gap) {
            Text("Section")
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(CollapsedColumns.costHeader)
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .frame(width: CollapsedColumns.amount, alignment: .trailing)
                .accessibilityAddTraits(.isHeader)
            Text(CollapsedColumns.currentHeader)
                .font(FaloTypography.caption.weight(.semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .frame(width: CollapsedColumns.amount, alignment: .trailing)
                .accessibilityAddTraits(.isHeader)
            Color.clear
                .frame(width: CollapsedColumns.trailing)
        }
        .padding(.horizontal, FaloSpacing.large)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Economy columns: Cost, Current value")
    }

    private func collapsibleCard<Content: View, Trailing: View>(
        title: String,
        isExpanded: Binding<Bool>,
        purchase: Decimal?,
        current: Decimal?,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() },
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            HStack(alignment: .center, spacing: CollapsedColumns.gap) {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        isExpanded.wrappedValue.toggle()
                    }
                } label: {
                    HStack(spacing: FaloSpacing.xSmall) {
                        Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .frame(width: 12, alignment: .center)
                        Text(title)
                            .font(FaloTypography.sectionHeading)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(title)
                .accessibilityValue(isExpanded.wrappedValue ? "Expanded" : "Collapsed")

                collapsedTotalSlot(
                    accessibilityLabel: CollapsedColumns.costHeader,
                    value: purchase
                )
                collapsedTotalSlot(
                    accessibilityLabel: CollapsedColumns.currentHeader,
                    value: current
                )

                trailing()
                    .frame(width: CollapsedColumns.trailing, alignment: .trailing)
            }

            if isExpanded.wrappedValue {
                content()
            }
        }
        .padding(FaloSpacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .faloRaisedSurface(fillOpacity: 0.55)
    }

    /// Always reserves the amount column width — blank when that total is unused.
    private func collapsedTotalSlot(accessibilityLabel: String, value: Decimal?) -> some View {
        Group {
            if let value {
                Text(money(value))
                    .font(FaloTypography.body.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityLabel("\(accessibilityLabel), \(money(value))")
            } else {
                Text("—")
                    .font(FaloTypography.body.weight(.semibold))
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityLabel("\(accessibilityLabel), none")
            }
        }
        .frame(width: CollapsedColumns.amount, alignment: .trailing)
    }

    private func emptyLine(_ text: String) -> some View {
        Text(text)
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
    }

    private func headerRow(_ columns: [String]) -> some View {
        HStack(spacing: FaloSpacing.small) {
            ForEach(Array(columns.enumerated()), id: \.offset) { index, title in
                Text(title)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: index >= 2 ? .trailing : .leading)
            }
        }
        .padding(.top, FaloSpacing.xSmall)
    }

    private func dataRow(_ columns: [String]) -> some View {
        HStack(spacing: FaloSpacing.small) {
            ForEach(Array(columns.enumerated()), id: \.offset) { index, value in
                Text(value)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: index >= 2 ? .trailing : .leading)
            }
        }
        .padding(.vertical, 2)
    }

    private func money(_ value: Decimal) -> String {
        CurrencyFormatting.string(value, currency: appSettings.currency, empty: "—")
    }

    private func moneyOptional(_ value: Decimal?) -> String {
        guard let value else { return "—" }
        return money(value)
    }
}

// MARK: - Editor

private struct EconomyLedgerEditorSheet: View {
    let kind: EconomyLedgerKind
    let entry: EconomyLedgerEntry?
    let onSave: (EconomyLedgerEntry) -> Void
    let onCancel: () -> Void

    @Environment(AppSettings.self) private var appSettings
    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var purchaseText: String = ""
    @State private var currentText: String = ""
    @State private var amountText: String = ""
    @State private var date: Date? = nil
    @State private var hasDate = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $title)
                if kind == .otherAsset {
                    TextField("Purchase Price (\(appSettings.currency.code))", text: $purchaseText)
                    TextField("Current Value (\(appSettings.currency.code))", text: $currentText)
                    Text("Leave Current Value empty to use Purchase Price.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                } else {
                    TextField("Amount (\(appSettings.currency.code))", text: $amountText)
                    Toggle("Date", isOn: $hasDate)
                    if hasDate {
                        DatePicker(
                            "Date",
                            selection: Binding(
                                get: { date ?? .now },
                                set: { date = $0 }
                            ),
                            displayedComponents: .date
                        )
                    }
                }
                TextField("Notes", text: $notes, axis: .vertical)
                    .lineLimit(3...6)
            }
            .formStyle(.grouped)
            .navigationTitle(entry == nil ? "Add \(kind.title)" : "Edit \(kind.title)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .frame(minWidth: 420, minHeight: 360)
        .onAppear { load() }
    }

    private func load() {
        guard let entry else {
            if kind == .education { hasDate = true; date = .now }
            return
        }
        title = entry.title
        notes = entry.notes
        purchaseText = CurrencyFormatting.editableNumericString(entry.purchasePrice)
        currentText = CurrencyFormatting.editableNumericString(entry.currentValue)
        amountText = CurrencyFormatting.editableNumericString(entry.amount)
        date = entry.date
        hasDate = entry.date != nil
    }

    private func save() {
        var next = entry ?? EconomyLedgerEntry(kind: kind, title: title)
        next.kind = kind
        next.title = title
        next.notes = notes
        switch kind {
        case .otherAsset:
            next.purchasePrice = CurrencyFormatting.parseAmount(purchaseText)
            next.currentValue = CurrencyFormatting.parseAmount(currentText)
            next.amount = nil
            next.date = nil
        case .education, .serviceIncome:
            next.amount = CurrencyFormatting.parseAmount(amountText)
            next.purchasePrice = nil
            next.currentValue = nil
            next.date = hasDate ? (date ?? .now) : nil
        }
        onSave(next)
    }
}
