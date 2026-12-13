//
//  NewInventoryItemView.swift
//  Bonsai World
//
//  New Inventory — Mac-aligned fields; Tools use Group → Type → Brand.
//

import SwiftUI

struct NewInventoryItemView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: (UUID) -> Void
    /// When true, Kind stays fixed (opened from a kind doorway such as Tools).
    private let kindLocked: Bool

    @State private var name: String = ""
    @State private var kind: InventoryStockKind
    @State private var catalogItemID: UUID?
    @State private var toolGroupID: UUID?
    @State private var brand: String = ""
    @State private var quantityText: String = "1"
    @State private var minimumText: String = "0"

    init(
        initialKind: InventoryStockKind = .consumable,
        kindLocked: Bool = false,
        onCreated: @escaping (UUID) -> Void
    ) {
        self.onCreated = onCreated
        self.kindLocked = kindLocked
        _kind = State(initialValue: initialKind)
    }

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
        NavigationStack {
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
                        TextField("Name", text: $name)
                            .accessibilityLabel("Name")
                    }

                    if !kindLocked {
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
                    }

                    LabeledContent("Quantity") {
                        TextField("Quantity", text: $quantityText)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    .accessibilityLabel("Quantity")

                    LabeledContent("Minimum") {
                        TextField("Minimum", text: $minimumText)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    .accessibilityLabel("Minimum")
                } footer: {
                    Text("Low stock when Quantity is below Minimum (or Quantity is 0).")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(kind == .tool ? "Add Tool" : "New Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }

    private func save() {
        guard let quantity = parsedQuantity, let minimum = parsedMinimum else { return }
        guard let item = library.addInventoryItem(
            name: resolvedName,
            kind: kind,
            quantity: quantity,
            minimumQuantity: minimum,
            catalogItemID: kind == .tool ? catalogItemID : nil,
            brand: kind == .tool ? brand : ""
        ) else { return }
        onCreated(item.id)
        dismiss()
    }
}

#Preview {
    NewInventoryItemView(onCreated: { _ in })
        .environment(DemoLibrary.preview)
}
