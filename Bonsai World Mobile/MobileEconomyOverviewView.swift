//
//  MobileEconomyOverviewView.swift
//  Bonsai World
//
//  iPhone Economy — same sections as Mac EconomyOverviewView (L1 + S1).
//

import SwiftUI

private enum MobileEconomyTreeSort: String, CaseIterable, Identifiable {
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

struct MobileEconomyOverviewView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    @Bindable private var regional = MobileRegionalPreferences.shared

    @State private var treeSort: MobileEconomyTreeSort = .species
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

    private var inCareTrees: [Tree] { library.trees.filter(\.isInCare) }

    private var soldTrees: [Tree] {
        library.trees
            .filter { !$0.isInCare && $0.disposalPrice != nil }
            .sorted { ($0.disposalDate ?? .distantPast) > ($1.disposalDate ?? .distantPast) }
    }

    private var ownedPots: [Pot] { library.orderedPots.filter(\.isEconomyAsset) }

    private var sortedTrees: [Tree] {
        switch treeSort {
        case .species:
            inCareTrees.sorted {
                let lhs = $0.botanicalName.isEmpty ? "—" : $0.botanicalName
                let rhs = $1.botanicalName.isEmpty ? "—" : $1.botanicalName
                let species = lhs.localizedStandardCompare(rhs)
                if species != .orderedSame { return species == .orderedAscending }
                return MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
            }
        case .name:
            inCareTrees.sorted {
                MobileTreePresentation.title(for: $0)
                    .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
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
        library.inventoryStock.compactMap { item -> Decimal? in
            guard let value = item.stockValue else { return nil }
            return Decimal(value)
        }.reduce(0, +)
    }

    private var otherAssets: [EconomyLedgerEntry] { library.economyEntries(kind: .otherAsset) }
    private var educationEntries: [EconomyLedgerEntry] { library.economyEntries(kind: .education) }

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

    private var moneySpent: Decimal {
        treePurchaseTotal + potPurchaseTotal + inventoryTotal + otherPurchaseTotal + educationTotal
    }

    private var holdings: Decimal {
        treeCurrentTotal + potCurrentTotal + inventoryTotal + otherCurrentTotal
    }

    private var income: Decimal { salesTotal }

    private var unrealizedChange: Decimal {
        let assetCost = treePurchaseTotal + potPurchaseTotal + inventoryTotal + otherPurchaseTotal
        return holdings - assetCost
    }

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
            .padding(.horizontal, FaloSpacing.large)
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.xLarge)
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Economy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: "Economy",
                    message: "Money and value for the collection. Open a section for trees, pots, inventory, sales, and ledger entries. Accounts at the bottom summarize Money spent, Holdings, and Income."
                )
            }
        }
        .sheet(item: $editorKind) { kind in
            MobileEconomyLedgerEditorSheet(
                kind: kind,
                entry: editingEntry,
                onSave: { entry in
                    _ = library.upsertEconomyLedgerEntry(entry)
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
                    library.deleteEconomyLedgerEntry(id: id)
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
                    ForEach(MobileEconomyTreeSort.allCases) { sort in
                        Text(sort.title).tag(sort)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            if sortedTrees.isEmpty {
                emptyLine("No trees in care.")
            } else {
                headerRow(["Name", "Species", "Purchase", "Current"])
                ForEach(sortedTrees) { tree in
                    Button {
                        appendMobileRoute(.tree(tree.id))
                    } label: {
                        dataRow([
                            MobileTreePresentation.title(for: tree),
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
            let priced = library.inventoryStock.filter { $0.stockValue != nil }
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
        collapsibleCard(
            title: "Sold trees",
            isExpanded: $salesExpanded,
            purchase: 0,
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
                        appendMobileRoute(.tree(tree.id))
                    } label: {
                        dataRow([
                            MobileTreePresentation.title(for: tree),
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
                .font(.system(size: CollapsedColumns.titleSize, weight: .semibold))
            }
        ) {
            if otherAssets.isEmpty {
                emptyLine("Add benches, books, or gear with purchase and current value.")
            } else {
                headerRow(["Name", "Purchase", "Current", ""])
                ForEach(otherAssets) { entry in
                    HStack(spacing: FaloSpacing.xSmall) {
                        dataRow([
                            entry.title,
                            moneyOptional(entry.economyPurchasePrice),
                            moneyOptional(entry.economyCurrentValue),
                            ""
                        ])
                        Menu {
                            Button("Edit") {
                                editingEntry = entry
                                editorKind = .otherAsset
                            }
                            Button("Delete", role: .destructive) {
                                confirmDeleteID = entry.id
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Education

    private var educationCard: some View {
        collapsibleCard(
            title: "Education / Courses",
            isExpanded: $educationExpanded,
            purchase: educationTotal,
            current: 0,
            trailing: {
                Button("Add") {
                    editingEntry = nil
                    editorKind = .education
                }
                .font(.system(size: CollapsedColumns.titleSize, weight: .semibold))
            }
        ) {
            if educationEntries.isEmpty {
                emptyLine("Workshops, courses, books, and mentoring go here.")
            } else {
                headerRow(["Name", "Date", "Spent", ""])
                ForEach(educationEntries) { entry in
                    HStack(spacing: FaloSpacing.xSmall) {
                        dataRow([
                            entry.title,
                            entry.date.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "—",
                            moneyOptional(entry.amount),
                            ""
                        ])
                        Menu {
                            Button("Edit") {
                                editingEntry = entry
                                editorKind = .education
                            }
                            Button("Delete", role: .destructive) {
                                confirmDeleteID = entry.id
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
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
            purchase: 0,
            current: 0
        ) {
            emptyLine("Later: income from courses you teach and maintenance work for others.")
        }
    }

    // MARK: - Accounts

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
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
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
                    .font(emphasize ? FaloTypography.caption.weight(.semibold) : FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                Text(detail)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Spacer(minLength: FaloSpacing.small)
            Text(money(value))
                .font(.system(size: emphasize ? 15 : 13, weight: emphasize ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .frame(width: CollapsedColumns.accountsAmount, alignment: .trailing)
        }
    }

    // MARK: - Collapsible chrome

    /// Same idea as Mac: fixed Cost / Current / Add widths so Add never shifts the numbers.
    private enum CollapsedColumns {
        /// Fits `149 287,60` at 12pt monospaced (currency code lives in Accounts / Settings).
        static let amount: CGFloat = 88
        static let accountsAmount: CGFloat = 120
        static let trailing: CGFloat = 36
        static let gap: CGFloat = FaloSpacing.xSmall
        static let titleSize: CGFloat = 13
        static let amountSize: CGFloat = 12
        static let costHeader = "Cost"
        static let currentHeader = "Current"
    }

    private var economyColumnHeaderBar: some View {
        HStack(alignment: .center, spacing: CollapsedColumns.gap) {
            Text("Section")
                .font(.system(size: CollapsedColumns.titleSize, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(CollapsedColumns.costHeader)
                .font(.system(size: CollapsedColumns.titleSize, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .frame(width: CollapsedColumns.amount, alignment: .trailing)
            Text(CollapsedColumns.currentHeader)
                .font(.system(size: CollapsedColumns.titleSize, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .frame(width: CollapsedColumns.amount, alignment: .trailing)
            // Always reserve Add column so headers line up with every row.
            Color.clear
                .frame(width: CollapsedColumns.trailing, height: 1)
        }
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
                    HStack(alignment: .center, spacing: FaloSpacing.xSmall) {
                        Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .frame(width: 12, alignment: .center)
                        Text(title)
                            .font(.system(size: CollapsedColumns.titleSize, weight: .semibold))
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .minimumScaleFactor(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)

                collapsedTotalSlot(value: purchase)
                collapsedTotalSlot(value: current)

                // Color.clear reserves width — EmptyView() would not, and Add would shift amounts.
                ZStack(alignment: .trailing) {
                    Color.clear
                        .frame(width: CollapsedColumns.trailing, height: 1)
                    trailing()
                }
                .frame(width: CollapsedColumns.trailing, alignment: .trailing)
            }

            if isExpanded.wrappedValue {
                content()
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    /// Fixed width + fixed font size + trailing alignment → last digit on one vertical line.
    private func collapsedTotalSlot(value: Decimal?) -> some View {
        Text(moneyColumn(value ?? 0))
            .font(.system(size: CollapsedColumns.amountSize, weight: .semibold).monospacedDigit())
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .lineLimit(1)
            .frame(width: CollapsedColumns.amount, alignment: .trailing)
    }

    /// Column amounts omit currency code so the figure fits without scaling (code in Accounts).
    private func moneyColumn(_ value: Decimal) -> String {
        MobileCurrencyFormatting.plainAmount(value)
    }

    private func emptyLine(_ text: String) -> some View {
        Text(text)
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.textSecondary)
    }

    private func headerRow(_ columns: [String]) -> some View {
        HStack(spacing: FaloSpacing.xSmall) {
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
        HStack(spacing: FaloSpacing.xSmall) {
            ForEach(Array(columns.enumerated()), id: \.offset) { index, value in
                Text(value)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, alignment: index >= 2 ? .trailing : .leading)
            }
        }
        .padding(.vertical, 2)
    }

    private func money(_ value: Decimal) -> String {
        MobileCurrencyFormatting.string(value, currency: regional.currency)
    }

    private func moneyOptional(_ value: Decimal?) -> String {
        guard let value else { return "—" }
        return money(value)
    }
}

// MARK: - Money formatting

private enum MobileCurrencyFormatting {
    static func string(_ amount: Decimal, currency: MobileAppCurrency) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.code
        formatter.locale = .current
        return formatter.string(from: amount as NSDecimalNumber)
            ?? "\(NSDecimalNumber(decimal: amount).stringValue) \(currency.code)"
    }

    /// Decimal amount only (no currency code) — same grouping/fraction as locale currency.
    static func plainAmount(_ amount: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.locale = .current
        return formatter.string(from: amount as NSDecimalNumber)
            ?? NSDecimalNumber(decimal: amount).stringValue
    }

    static func editableNumericString(_ amount: Decimal?) -> String {
        guard let amount else { return "" }
        return NSDecimalNumber(decimal: amount).stringValue
    }

    static func parseAmount(_ raw: String) -> Decimal? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        return Decimal(string: normalized)
    }
}

// MARK: - Editor

private struct MobileEconomyLedgerEditorSheet: View {
    let kind: EconomyLedgerKind
    let entry: EconomyLedgerEntry?
    let onSave: (EconomyLedgerEntry) -> Void
    let onCancel: () -> Void

    @Bindable private var regional = MobileRegionalPreferences.shared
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
                    TextField("Purchase Price (\(regional.currency.code))", text: $purchaseText)
                        .keyboardType(.decimalPad)
                    TextField("Current Value (\(regional.currency.code))", text: $currentText)
                        .keyboardType(.decimalPad)
                    Text("Leave Current Value empty to use Purchase Price.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    TextField("Amount (\(regional.currency.code))", text: $amountText)
                        .keyboardType(.decimalPad)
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
            .navigationTitle(entry == nil ? "Add \(kind.title)" : "Edit \(kind.title)")
            .navigationBarTitleDisplayMode(.inline)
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
        .onAppear { load() }
    }

    private func load() {
        guard let entry else {
            if kind == .education { hasDate = true; date = .now }
            return
        }
        title = entry.title
        notes = entry.notes
        purchaseText = MobileCurrencyFormatting.editableNumericString(entry.purchasePrice)
        currentText = MobileCurrencyFormatting.editableNumericString(entry.currentValue)
        amountText = MobileCurrencyFormatting.editableNumericString(entry.amount)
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
            next.purchasePrice = MobileCurrencyFormatting.parseAmount(purchaseText)
            next.currentValue = MobileCurrencyFormatting.parseAmount(currentText)
            next.amount = nil
            next.date = nil
        case .education, .serviceIncome:
            next.amount = MobileCurrencyFormatting.parseAmount(amountText)
            next.purchasePrice = nil
            next.currentValue = nil
            next.date = hasDate ? (date ?? .now) : nil
        }
        onSave(next)
    }
}

#Preview {
    NavigationStack {
        MobileEconomyOverviewView()
    }
    .environment(DemoLibrary.preview)
}
