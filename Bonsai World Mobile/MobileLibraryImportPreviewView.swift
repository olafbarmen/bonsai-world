//
//  MobileLibraryImportPreviewView.swift
//  Bonsai World
//
//  ZIP restore: everything checked by default; grower can uncheck (Mac parity).
//

import SwiftUI

struct MobileLibraryImportPreviewView: View {
    let treeCount: Int
    let onCancel: () -> Void
    let onConfirm: (Set<MobileLibraryRestoreSection>) -> Void

    @State private var selected = Set(MobileLibraryRestoreSection.allCases)

    private var allSelected: Bool {
        selected.count == MobileLibraryRestoreSection.allCases.count
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("The ZIP has \(treeCount) trees. Everything is checked by default — uncheck any area you want to keep as it is now.")
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }

                Section {
                    ForEach(MobileLibraryRestoreSection.allCases) { section in
                        Toggle(section.title, isOn: Binding(
                            get: { selected.contains(section) },
                            set: { isOn in
                                if isOn { selected.insert(section) }
                                else { selected.remove(section) }
                            }
                        ))
                    }
                } header: {
                    HStack {
                        Text("Include from backup")
                        Spacer()
                        Button(allSelected ? "Uncheck all" : "Check all") {
                            if allSelected {
                                selected.removeAll()
                            } else {
                                selected = Set(MobileLibraryRestoreSection.allCases)
                            }
                        }
                        .font(FaloTypography.caption)
                    }
                }
            }
            .navigationTitle("Load backup (ZIP)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(allSelected ? "Replace library" : "Replace selected") {
                        onConfirm(selected)
                    }
                    .disabled(selected.isEmpty)
                }
            }
        }
    }
}
