//
//  InventoryItemProfileView.swift
//  Bonsai World
//
//  Inventory item profile — permanent labels; Tools use Group → Type → Brand.
//

import SwiftUI

struct InventoryItemProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let itemID: UUID

    @State private var name: String = ""
    @State private var kind: InventoryStockKind = .consumable
    @State private var catalogItemID: UUID?
    @State private var toolGroupID: UUID?
    @State private var brand: String = ""
    @State private var quantityText: String = "1"
    @State private var minimumText: String = "0"
    @State private var didLoad = false
    @State private var confirmDelete = false

    private var item: InventoryStockItem? { library.inventoryItem(id: itemID) }

    private var parsedQuantity: Double? {
        Double(quantityText.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    private var parsedMinimum: Double? {
        Double(minimumText.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    private var resolvedName: String {
        if kind == .tool, let catalogItemID,
           let tool = library.referenceCatalog.tools.first(where: { $0.id == catalogItemID }) {
            return tool.name
        }
        return name
    }

    private var canSave: Bool {
        let qtyOK = (parsedQuantity ?? -1) >= 0
        let minOK = (parsedMinimum ?? -1) >= 0
        if kind == .tool {
            return catalogItemID != nil && qtyOK && minOK
        }
        return !resolvedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && qtyOK && minOK
    }

    var body: some View {
        Group {
            if item != nil {
                form
            } else {
                ContentUnavailableView("Item not found", systemImage: "shippingbox")
            }
        }
        .onAppear { loadIfNeeded() }
    }

    private var form: some View {
        Form {
            Section {
                if kind == .tool {
                    ToolStockCatalogFields(
                        catalogItemID: $catalogItemID,
                        brand: $brand,
                        toolGroupID: $toolGroupID,
                        toolGroups: library.referenceCatalog.toolGroups,
                        tools: library.referenceCatalog.tools,
                        toolBrands: library.referenceCatalog.toolBrands
                    )
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
                        TextField("Name", text: $name)
                            .accessibilityLabel("Name")
                        if let item, library.isInventoryLowStock(item) {
                            Text("Low")
                                .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.statusAttention)
                                .accessibilityLabel("Low stock")
                        }
                    }
                }

                Picker("Kind", selection: $kind) {
                    ForEach(InventoryStockKind.allCases) { value in
                        Text(value.title).tag(value)
                    }
                }
                .accessibilityLabel("Kind")
                .onChange(of: kind) { _, newKind in
                    if newKind != .tool {
                        catalogItemID = nil
                        toolGroupID = nil
                        brand = ""
                    }
                }

                LabeledContent("Quantity") {
                    TextField("Quantity", text: $quantityText)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                .accessibilityLabel("Quantity")

                HStack(spacing: FaloSpacing.medium) {
                    Button {
                        adjustQuantity(by: -1)
                    } label: {
                        Text("−")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Decrease quantity by 1")

                    Button {
                        adjustQuantity(by: 1)
                    } label: {
                        Text("+")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Increase quantity by 1")
                }

                LabeledContent("Minimum") {
                    TextField("Minimum", text: $minimumText)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                }
                .accessibilityLabel("Minimum")
            } footer: {
                Text("Low stock when Quantity is below Minimum (or Quantity is 0).")
            }

            Section {
                Button("Delete Item", role: .destructive) {
                    confirmDelete = true
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
                .accessibilityLabel("Delete Item")
                .accessibilityHint("Remove this inventory item from the library.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(item?.name ?? "Item")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
            }
        }
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .confirmationDialog(
            "Delete this item?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                library.deleteInventoryItem(id: itemID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes the stock line from Inventory.")
        }
    }

    private func loadIfNeeded() {
        guard !didLoad, let item else { return }
        name = item.name
        kind = item.kind
        catalogItemID = item.catalogItemID
        brand = item.brand
        toolGroupID = ToolStockCatalogFields.groupID(
            forCatalogItemID: item.catalogItemID,
            tools: library.referenceCatalog.tools
        )
        quantityText = item.quantity.formatted(.number.precision(.fractionLength(0...2)))
        minimumText = item.minimumQuantity.formatted(.number.precision(.fractionLength(0...2)))
        didLoad = true
    }

    private func save() {
        guard let quantity = parsedQuantity, let minimum = parsedMinimum else { return }
        library.updateInventoryItem(
            id: itemID,
            name: resolvedName,
            kind: kind,
            quantity: quantity,
            minimumQuantity: minimum,
            catalogItemID: kind == .tool ? catalogItemID : nil,
            brand: kind == .tool ? brand : nil
        )
    }

    private func adjustQuantity(by delta: Double) {
        library.adjustInventoryQuantity(id: itemID, by: delta)
        if let item = library.inventoryItem(id: itemID) {
            quantityText = item.quantity.formatted(.number.precision(.fractionLength(0...2)))
        }
    }
}

#Preview {
    NavigationStack {
        InventoryItemProfileView(itemID: UUID())
    }
    .environment(DemoLibrary.preview)
}
