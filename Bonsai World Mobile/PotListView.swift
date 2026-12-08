//
//  PotListView.swift
//  Bonsai World
//
//  Field Inventory → Pots — Mac PotListView titles, status filter, and row facts.
//

import SwiftUI

private enum MobilePotListFilter: String, CaseIterable, Identifiable {
    case active
    case available
    case reserved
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
        case .reserved: "Reserved"
        case .inUse: "In Use"
        case .sold: "Sold"
        case .broken: "Broken"
        case .retired: "Retired"
        case .all: "All"
        }
    }

    func matches(_ status: PotStatus) -> Bool {
        switch self {
        case .active: status == .available || status == .reserved || status == .inUse
        case .available: status == .available
        case .reserved: status == .reserved
        case .inUse: status == .inUse
        case .sold: status == .sold
        case .broken: status == .broken
        case .retired: status == .retired
        case .all: true
        }
    }
}

struct PotListView: View {
    @Environment(DemoLibrary.self) private var library
    @Bindable private var regional = MobileRegionalPreferences.shared

    var onCreatedPot: ((UUID) -> Void)? = nil

    @State private var filter: MobilePotListFilter = .active
    @State private var isShowingNew = false
    @State private var pendingCreatedID: UUID?
    @State private var potPendingDelete: UUID?
    @State private var confirmDelete = false

    private var displayedPots: [Pot] {
        library.orderedPots.filter { filter.matches($0.status) }
    }

    var body: some View {
        Group {
            if library.orderedPots.isEmpty {
                ContentUnavailableView {
                    Label("No Pots", systemImage: "shippingbox")
                } description: {
                    Text("Add an inventory pot.")
                } actions: {
                    Button("New Pot") { isShowingNew = true }
                        .accessibilityLabel("New Pot")
                }
            } else {
                potList
            }
        }
        .navigationTitle("Pots")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: FaloSpacing.small) {
                    MobileContextualHelpButton(
                        title: "Pots",
                        message: "Inventory pots. Open a pot for size, brand, and the tree using it. New Pot adds one."
                    )
                    Button("New Pot") { isShowingNew = true }
                        .accessibilityLabel("New Pot")
                }
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedID {
                pendingCreatedID = nil
                onCreatedPot?(id)
            }
        }) {
            NewPotView { id in
                pendingCreatedID = id
            }
        }
        .confirmationDialog(
            "Delete this pot?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = potPendingDelete {
                    library.deletePot(id: id)
                }
                potPendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                potPendingDelete = nil
            }
        }
    }

    private var potList: some View {
        List {
            Section {
                Picker("Filter", selection: $filter) {
                    ForEach(MobilePotListFilter.allCases) { value in
                        Text(value.title).tag(value)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityLabel("Filter")
            }

            if displayedPots.isEmpty {
                Section {
                    Text("No pots match this filter.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                }
            } else {
                Section {
                    ForEach(displayedPots) { pot in
                        NavigationLink(value: MobileRoute.pot(pot.id)) {
                            potRow(pot)
                        }
                        .mobileTreeListRow()
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button("Delete", role: .destructive) {
                                potPendingDelete = pot.id
                                confirmDelete = true
                            }
                            .accessibilityLabel("Delete Pot")
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    private func potRow(_ pot: Pot) -> some View {
        let treeName: String = {
            guard let treeID = pot.linkedTreeID ?? (pot.status == .reserved ? pot.reservedForTreeID : nil),
                  let tree = library.tree(id: treeID)
            else { return "" }
            return MobileTreePresentation.title(for: tree)
        }()
        let typeName = library.orderedPotTypes.first { $0.id == pot.potTypeID }?.name ?? ""
        let brandName = pot.brandID.flatMap { library.potBrand(id: $0)?.name } ?? ""
        let makerName = pot.makerID.flatMap { library.potMaker(id: $0)?.name } ?? ""
        let metaParts = [typeName, brandName, makerName]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let size = sizeSummary(for: pot)
        return HStack(spacing: FaloSpacing.medium) {
            potThumbnail(pot.listImageID)
            VStack(alignment: .leading, spacing: 2) {
                Text(library.displayName(for: pot))
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                if !metaParts.isEmpty {
                    Text(metaParts.joined(separator: " · "))
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
                if !size.isEmpty {
                    Text(size)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                Text(pot.status.title)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if !treeName.isEmpty {
                    Text(treeName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }

    @ViewBuilder
    private func potThumbnail(_ imageID: UUID?) -> some View {
        if let imageID {
            MobileAssetImage(imageID: imageID)
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        } else {
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 20))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
                .frame(width: 56, height: 56)
                .background(BonsaiWorldColors.surface)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                        .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                }
                .accessibilityLabel("No photo")
        }
    }

    private func sizeSummary(for pot: Pot) -> String {
        let system = regional.measurementSystem
        let segments: [(String, Int?, MobileLinearMeasurementRole)] = [
            ("L", pot.lengthMillimetres, .width),
            ("W", pot.widthMillimetres, .width),
            ("H", pot.heightMillimetres, .height),
            ("D", pot.diameterMillimetres, .diameter),
        ]
        return segments.compactMap { label, millimetres, role in
            guard let millimetres, let value = displayMeasurement(millimetres, role: role, system: system)
            else { return nil }
            return "\(label) \(value)"
        }
        .joined(separator: " · ")
    }

    private func displayMeasurement(
        _ millimetres: Int,
        role: MobileLinearMeasurementRole,
        system: MobileMeasurementSystem
    ) -> String? {
        switch (system, role) {
        case (.metric, .height), (.metric, .width):
            let cm = Decimal(millimetres) / 10
            return "\(cm) cm"
        case (.metric, .diameter):
            return "\(millimetres) mm"
        case (.imperial, _):
            let inches = (Decimal(millimetres) / Decimal(string: "25.4")!) as NSDecimalNumber
            let rounded = (inches.doubleValue * 10).rounded() / 10
            return "\(rounded) in"
        }
    }
}

#Preview {
    NavigationStack {
        PotListView()
    }
    .environment(DemoLibrary.preview)
}
