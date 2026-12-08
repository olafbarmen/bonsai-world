//
//  EditCollectionView.swift
//  Bonsai World
//
//  Field Collection edit — name, description, Delete. Save / Cancel.
//  Text lives on a class session so SwiftUI remounts cannot wipe typing.
//  DemoLibrary poll is paused while this sheet is open.
//

import SwiftUI

@Observable
final class CollectionEditSession: Identifiable {
    let id: UUID
    var name: String
    var collectionDescription: String

    init(id: UUID, name: String, collectionDescription: String) {
        self.id = id
        self.name = name
        self.collectionDescription = collectionDescription
    }
}

struct EditCollectionView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @Bindable var session: CollectionEditSession
    @State private var confirmDelete = false

    private var canSave: Bool {
        !session.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Collection Name", text: $session.name)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityLabel("Collection Name")

                    TextField("Description", text: $session.collectionDescription, axis: .vertical)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(2...6)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityLabel("Description")
                } header: {
                    Text("Identity")
                }

                Section {
                    Button("Delete Collection", role: .destructive) {
                        confirmDelete = true
                    }
                    .font(FaloTypography.caption)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Delete Collection")
                    .accessibilityHint("Remove this collection grouping. Trees stay in the library.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Edit Collection")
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
            .toolbarColorScheme(.light, for: .navigationBar)
            .confirmationDialog(
                "Delete this collection?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    library.deleteCollection(id: session.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Trees stay in the library. Only this collection grouping is removed.")
            }
        }
        .preferredColorScheme(.light)
        .onAppear { library.beginFormEditing() }
        .onDisappear { library.endFormEditing() }
    }

    private func save() {
        library.updateCollection(
            id: session.id,
            name: session.name,
            description: session.collectionDescription
        )
        dismiss()
    }
}

#Preview {
    EditCollectionView(
        session: CollectionEditSession(
            id: UUID(),
            name: "Altan",
            collectionDescription: "Evening group"
        )
    )
    .environment(DemoLibrary.preview)
}
