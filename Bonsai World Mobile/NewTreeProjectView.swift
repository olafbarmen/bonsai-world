//
//  NewTreeProjectView.swift
//  Bonsai World
//
//  New Project sheet — Mac NewTreeProjectSheet (title, goal, style, optional tree).
//

import SwiftUI

struct NewTreeProjectView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    var onCreated: (UUID) -> Void

    @State private var title = ""
    @State private var goalNotes = ""
    @State private var purpose: TreeProjectPurpose?
    @State private var styleID: UUID?
    @State private var treeID: UUID?
    @State private var styles: [Style] = []

    private var canCreate: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                    TextField("Goal / approach", text: $goalNotes, axis: .vertical)
                        .lineLimit(3...6)
                    Picker("Purpose", selection: $purpose) {
                        Text("Select Purpose").tag(Optional<TreeProjectPurpose>.none)
                        ForEach(TreeProjectPurpose.allCases) { option in
                            Text(option.title).tag(Optional(option))
                        }
                    }
                    Picker("Style", selection: $styleID) {
                        Text("Select Style").tag(Optional<UUID>.none)
                        ForEach(styles) { style in
                            Text(style.name).tag(Optional(style.id))
                        }
                    }
                }

                Section {
                    NavigationLink {
                        MobileSelectTreePicker(
                            treeID: $treeID,
                            allowsNone: true,
                            noneTitle: "None",
                            navigationTitle: "Link Tree"
                        )
                    } label: {
                        MobileSelectedTreeLinkLabel(
                            title: "Link tree",
                            treeID: treeID,
                            placeholder: "None"
                        )
                    }
                    Text("Optional. Links a My Trees entry and can fill style / species.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } header: {
                    Text("Tree")
                }
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        guard let created = library.addTreeProject(
                            title: title,
                            goalNotes: goalNotes,
                            purpose: purpose,
                            styleID: styleID,
                            treeID: treeID
                        ) else { return }
                        onCreated(created.id)
                        dismiss()
                    }
                    .disabled(!canCreate)
                }
            }
            .onAppear {
                styles = library.orderedStyles
            }
        }
    }
}
