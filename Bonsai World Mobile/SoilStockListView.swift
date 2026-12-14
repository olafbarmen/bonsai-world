//
//  SoilStockListView.swift
//  Bonsai World
//
//  Inventory → Soil — bag stock list (Mac Soil).
//

import SwiftUI

struct SoilStockListView: View {
    @Environment(DemoLibrary.self) private var library

    var onOpenItem: ((UUID) -> Void)? = nil

    @State private var isShowingNew = false
    @State private var pendingCreatedID: UUID?

    var body: some View {
        Group {
            if library.orderedSoilStockItems.isEmpty {
                ContentUnavailableView {
                    Label("No soil stock yet", systemImage: "square.stack.3d.up")
                } description: {
                    Text("Add bags of pumice, akadama, and other materials.")
                } actions: {
                    Button("Add Soil") { isShowingNew = true }
                }
            } else {
                List {
                    ForEach(library.orderedSoilStockItems) { item in
                        Button {
                            onOpenItem?(item.id)
                        } label: {
                            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                                Text(library.soilComponentName(for: item.componentID))
                                    .font(FaloTypography.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                                Text(
                                    "\(item.grainSize.displayTitle) · \(bagCaption(item.bagCount)) · \(litersCaption(item.estimatedVolumeLiters)) estimated"
                                )
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textTertiary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
            }
        }
        .navigationTitle("Soil")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileToolbarHelpAndAction(
                    helpTitle: "Soil",
                    helpMessage: "Bag stock for soil materials. Open a line to edit bags and minimum stock. Soil Mixes are a separate list.",
                    actionAccessibilityLabel: "Add Soil",
                    action: { isShowingNew = true }
                ) {
                    Text("Add Soil")
                }
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedID {
                pendingCreatedID = nil
                onOpenItem?(id)
            }
        }) {
            NewSoilStockView { id in
                pendingCreatedID = id
            }
        }
    }

    private func bagCaption(_ count: Double) -> String {
        let formatted = count.formatted(.number.precision(.fractionLength(0...1)))
        return count == 1 ? "\(formatted) bag" : "\(formatted) bags"
    }

    private func litersCaption(_ liters: Double) -> String {
        "\(liters.formatted(.number.precision(.fractionLength(0...1)))) L"
    }
}
