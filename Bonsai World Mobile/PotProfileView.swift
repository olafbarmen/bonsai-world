//
//  PotProfileView.swift
//  Bonsai World
//
//  Inventory Pot profile — status, identity, linked tree.
//

import PhotosUI
import SwiftUI
import UIKit

struct PotProfileView: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    let potID: UUID

    @State private var name = ""
    @State private var material = ""
    @State private var shape = ""
    @State private var condition = ""
    @State private var notes = ""
    @State private var status: PotStatus = .available
    @State private var didLoad = false
    @State private var confirmDelete = false
    @State private var isShowingAddPhotoOptions = false
    @State private var isPhotoPickerPresented = false
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var isShowingCamera = false
    @State private var photoPendingRemoval: UUID?
    @State private var confirmRemovePhoto = false

    private var pot: Pot? { library.pot(id: potID) }

    private var editableStatuses: [PotStatus] {
        var cases = PotStatus.allCases.filter { $0 != .reserved }
        if status == .reserved {
            cases.insert(.reserved, at: 0)
        }
        return cases
    }

    var body: some View {
        Group {
            if let pot {
                form(pot)
            } else {
                ContentUnavailableView("Pot not found", systemImage: "shippingbox")
            }
        }
        .onAppear { loadIfNeeded() }
    }

    private func form(_ pot: Pot) -> some View {
        Form {
            Section("Identity") {
                TextField("Name", text: $name)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Name")
                TextField("Material", text: $material)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Material")
                TextField("Shape", text: $shape)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Shape")
                TextField("Condition", text: $condition)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Condition")
                Picker("Status", selection: $status) {
                    ForEach(editableStatuses, id: \.self) { value in
                        Text(value.title).tag(value)
                    }
                }
                .accessibilityLabel("Status")
            }

            photosSection(pot)

            if pot.status == .reserved, let treeID = pot.reservedForTreeID, let tree = library.tree(id: treeID) {
                Section("Reserved for") {
                    NavigationLink(value: MobileRoute.tree(treeID)) {
                        Text(MobileTreePresentation.title(for: tree))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }

            if let treeID = pot.linkedTreeID, let tree = library.tree(id: treeID) {
                Section("Linked Tree") {
                    NavigationLink(value: MobileRoute.tree(treeID)) {
                        Text(MobileTreePresentation.title(for: tree))
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                    Button("Remove from Tree", role: .destructive) {
                        _ = library.unassignCurrentPot(fromTreeID: treeID)
                        status = .available
                    }
                }
            }

            if !pot.history.isEmpty {
                Section("History") {
                    ForEach(pot.history.reversed().prefix(12)) { entry in
                        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                            Text(entry.kind.title)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            if !entry.note.isEmpty {
                                Text(entry.note)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                            }
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }

            Section("Notes") {
                TextEditor(text: $notes)
                    .frame(minHeight: 88)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityLabel("Notes")
            }

            Section {
                Button("Delete Pot", role: .destructive) {
                    confirmDelete = true
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(library.displayName(for: pot))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .fontWeight(.semibold)
            }
        }
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .confirmationDialog(
            "Delete this pot?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                library.deletePot(id: potID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(
            "Remove this photo?",
            isPresented: $confirmRemovePhoto,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                if let imageID = photoPendingRemoval {
                    library.removePhoto(fromPot: potID, imageID: imageID)
                }
                photoPendingRemoval = nil
            }
            Button("Cancel", role: .cancel) {
                photoPendingRemoval = nil
            }
        }
        .confirmationDialog("Add Photo", isPresented: $isShowingAddPhotoOptions, titleVisibility: .visible) {
            if MobilePhotoImport.isCameraAvailable {
                Button("Take Photo") { isShowingCamera = true }
            }
            Button("Choose from Photos") { isPhotoPickerPresented = true }
            Button("Cancel", role: .cancel) {}
        }
        .photosPicker(isPresented: $isPhotoPickerPresented, selection: $photoPickerItem, matching: .images)
        .onChange(of: photoPickerItem) { _, newItem in
            guard let newItem else { return }
            Task { await importPickedItem(newItem) }
        }
        .fullScreenCover(isPresented: $isShowingCamera) {
            MobileCameraPicker(
                onImage: { image in
                    isShowingCamera = false
                    importCameraImage(image)
                },
                onCancel: { isShowingCamera = false }
            )
            .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private func photosSection(_ pot: Pot) -> some View {
        Section("Photos") {
            if pot.imageIDs.isEmpty {
                Text("No photos yet.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: FaloSpacing.small) {
                        ForEach(pot.imageIDs, id: \.self) { imageID in
                            Button {
                                library.setPrimaryImage(potID: pot.id, imageID: imageID)
                            } label: {
                                ZStack(alignment: .bottomLeading) {
                                    MobileAssetImage(imageID: imageID)
                                    if pot.primaryImageID == imageID {
                                        Text("Primary")
                                            .font(FaloTypography.caption)
                                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                                            .padding(.horizontal, FaloSpacing.xSmall)
                                            .padding(.vertical, 2)
                                            .background(BonsaiWorldColors.surface.opacity(0.92))
                                            .clipShape(RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous))
                                            .padding(FaloSpacing.xSmall)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Set as Primary") {
                                    library.setPrimaryImage(potID: pot.id, imageID: imageID)
                                }
                                Button("Remove Photo", role: .destructive) {
                                    photoPendingRemoval = imageID
                                    confirmRemovePhoto = true
                                }
                            }
                            .accessibilityLabel(pot.primaryImageID == imageID ? "Primary photo" : "Set as primary photo")
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }

            Button("Add Photo") {
                isShowingAddPhotoOptions = true
            }
            .font(FaloTypography.caption)
            .foregroundStyle(BonsaiWorldColors.accent)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
            .listRowBackground(BonsaiWorldColors.surface)
            .accessibilityLabel("Add Photo")
        }
    }

    private func importPickedItem(_ item: PhotosPickerItem) async {
        photoPickerItem = nil
        guard let jpeg = await MobilePhotoImport.jpeg(from: item) else { return }
        _ = library.addPhoto(
            toPot: potID,
            slot: .identity,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName
        )
    }

    private func importCameraImage(_ image: UIImage) {
        guard let jpeg = MobilePhotoImport.jpeg(from: image, fileName: "camera.jpg") else { return }
        _ = library.addPhoto(
            toPot: potID,
            slot: .identity,
            jpegData: jpeg.data,
            width: jpeg.width,
            height: jpeg.height,
            fileName: jpeg.fileName
        )
    }

    private func loadIfNeeded() {
        guard !didLoad, let pot else { return }
        name = pot.name
        material = pot.material
        shape = pot.shape
        condition = pot.condition
        notes = pot.notes
        status = pot.status
        didLoad = true
    }

    private func save() {
        if status != .inUse, let pot, let treeID = pot.linkedTreeID {
            _ = library.unassignCurrentPot(fromTreeID: treeID)
        }
        library.updatePot(
            id: potID,
            name: name,
            material: material,
            shape: shape,
            condition: condition,
            notes: notes,
            status: status
        )
    }
}

#Preview {
    NavigationStack {
        PotProfileView(potID: UUID())
    }
    .environment(DemoLibrary.preview)
}
