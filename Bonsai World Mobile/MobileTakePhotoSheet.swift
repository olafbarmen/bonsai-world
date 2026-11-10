//
//  MobileTakePhotoSheet.swift
//  Bonsai World
//
//  Take Photo: pick where the photo belongs, then the camera.
//  The JPEG is stored on that record and copied to the camera roll.
//

import SwiftUI

struct MobileTakePhotoSheet: View {
    @Environment(DemoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var path = NavigationPath()
    @State private var target: PhotoTarget?
    @State private var isShowingCamera = false
    @State private var cameraMissing = false
    @State private var isCreatingTree = false
    @State private var isCreatingPot = false
    @State private var isCreatingInventory = false
    @State private var isCreatingSeeds = false
    @State private var isCreatingTrip = false
    @State private var isPickingTrip = false
    @State private var openNewTripAfterPicker = false
    @State private var pendingTreeID: UUID?
    @State private var pendingPotID: UUID?
    @State private var pendingInventoryID: UUID?
    @State private var pendingSeedID: UUID?
    @State private var pendingFindID: UUID?
    @State private var pendingTripID: UUID?
    @State private var pickedTripID: UUID?
    @State private var findTrip: FindTrip?

    var body: some View {
        NavigationStack(path: $path) {
            kindList
                .navigationDestination(for: PhotoKind.self) { kind in
                    recordList(kind)
                }
                .navigationDestination(for: PotPick.self) { pick in
                    potSlots(pick)
                }
                .navigationDestination(for: ShapingTreePick.self) { pick in
                    shapingAreas(pick)
                }
        }
        .fullScreenCover(isPresented: $isShowingCamera) {
            MobileCameraPicker(
                onImage: { image in
                    isShowingCamera = false
                    store(image)
                },
                onCancel: { isShowingCamera = false }
            )
            .ignoresSafeArea()
        }
        .alert("Camera is not available.", isPresented: $cameraMissing) {
            Button("OK", role: .cancel) {}
        }
        .sheet(isPresented: $isCreatingTree, onDismiss: {
            guard let id = pendingTreeID else { return }
            pendingTreeID = nil
            capture(.tree(id))
        }) {
            NewTreeView { pendingTreeID = $0 }
                .environment(library)
        }
        .sheet(isPresented: $isCreatingPot, onDismiss: {
            guard let id = pendingPotID else { return }
            pendingPotID = nil
            path.append(PotPick(id: id))
        }) {
            NewPotView { pendingPotID = $0 }
                .environment(library)
        }
        .sheet(isPresented: $isCreatingInventory, onDismiss: {
            guard let id = pendingInventoryID else { return }
            pendingInventoryID = nil
            capture(.inventory(id))
        }) {
            NewInventoryItemView { pendingInventoryID = $0 }
                .environment(library)
        }
        .sheet(isPresented: $isCreatingSeeds, onDismiss: {
            guard let id = pendingSeedID else { return }
            pendingSeedID = nil
            capture(.seed(id))
        }) {
            NewSeedBatchView { pendingSeedID = $0 }
                .environment(library)
        }
        .sheet(isPresented: $isPickingTrip, onDismiss: {
            if let id = pickedTripID {
                pickedTripID = nil
                findTrip = FindTrip(id: id)
            } else if openNewTripAfterPicker {
                openNewTripAfterPicker = false
                isCreatingTrip = true
            }
        }) {
            findTripPicker
        }
        .sheet(isPresented: $isCreatingTrip, onDismiss: {
            guard let id = pendingTripID else { return }
            pendingTripID = nil
            findTrip = FindTrip(id: id)
        }) {
            NewYamadoriView { pendingTripID = $0 }
                .environment(library)
        }
        .sheet(item: $findTrip, onDismiss: {
            guard let id = pendingFindID else { return }
            pendingFindID = nil
            capture(.find(id))
        }) { trip in
            NewYamadoriFindView(tripID: trip.id) { pendingFindID = $0 }
                .environment(library)
        }
    }

    private var kindList: some View {
        List(PhotoKind.allCases) { kind in
            NavigationLink(kind.title, value: kind)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .listRowBackground(BonsaiWorldColors.surface)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Take Photo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
    }

    @ViewBuilder
    private func recordList(_ kind: PhotoKind) -> some View {
        let rows = records(for: kind)
        List {
            if kind == .tree || kind == .shaping {
                let trees = allTrees
                if trees.isEmpty {
                    Text("Empty")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(trees) { tree in
                        treePickRow(tree, kind: kind)
                            .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            } else if rows.isEmpty {
                Text("Empty")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .listRowBackground(BonsaiWorldColors.surface)
            } else {
                ForEach(rows) { row in
                    recordRow(kind: kind, row: row)
                        .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let title = kind.createTitle {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(title) { beginCreate(kind) }
                        .accessibilityLabel(title)
                }
            }
        }
    }

    private func beginCreate(_ kind: PhotoKind) {
        switch kind {
        case .tree:
            isCreatingTree = true
        case .pot:
            isCreatingPot = true
        case .inventory:
            isCreatingInventory = true
        case .seeds:
            isCreatingSeeds = true
        case .find:
            let trips = library.orderedYamadoriTrips
            if trips.isEmpty {
                isCreatingTrip = true
            } else if trips.count == 1, let trip = trips.first {
                findTrip = FindTrip(id: trip.id)
            } else {
                isPickingTrip = true
            }
        case .soil, .shaping:
            break
        }
    }

    private var findTripPicker: some View {
        NavigationStack {
            List(library.orderedYamadoriTrips) { trip in
                Button {
                    pickedTripID = trip.id
                    isPickingTrip = false
                } label: {
                    Text(trip.displayName.isEmpty ? "Yamadori" : trip.displayName)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .listRowBackground(BonsaiWorldColors.surface)
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(BonsaiWorldColors.canvas)
            .navigationTitle("Yamadories")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPickingTrip = false }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New Yamadori") {
                        openNewTripAfterPicker = true
                        isPickingTrip = false
                    }
                    .accessibilityLabel("New Yamadori")
                }
            }
        }
    }

    @ViewBuilder
    private func treePickRow(_ tree: Tree, kind: PhotoKind) -> some View {
        let name = MobileTreePresentation.title(for: tree)
        let number = MobileTreePresentation.bonsaiNameLine(for: tree)
        if kind == .shaping {
            NavigationLink(value: ShapingTreePick(id: tree.id)) {
                treePickLabel(tree, name: name, number: number)
            }
            .buttonStyle(.plain)
        } else {
            Button {
                capture(.tree(tree.id))
            } label: {
                treePickLabel(tree, name: name, number: number)
            }
            .buttonStyle(.plain)
        }
    }

    private func treePickLabel(_ tree: Tree, name: String, number: String) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.medium) {
            if tree.listImageID != nil {
                MobileTreeImage(tree: tree, style: .list)
            }
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Text(name)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(1)
                if !number.isEmpty, number != name {
                    Text(number)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func recordRow(kind: PhotoKind, row: PhotoRow) -> some View {
        switch kind {
        case .pot:
            NavigationLink(row.title, value: PotPick(id: row.id))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        case .shaping:
            NavigationLink(row.title, value: ShapingTreePick(id: row.id))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        default:
            Button {
                capture(target(for: kind, id: row.id))
            } label: {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(row.title)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if let subtitle = row.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
    }

    private func potSlots(_ pick: PotPick) -> some View {
        let name = library.pot(id: pick.id).map { library.displayName(for: $0) } ?? "Pot"
        return List {
            Button("Identity") { capture(.pot(pick.id, .identity)) }
            Button("Actual Stamp Photos") { capture(.pot(pick.id, .stamp)) }
        }
        .font(FaloTypography.caption)
        .foregroundStyle(BonsaiWorldColors.textPrimary)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func shapingAreas(_ pick: ShapingTreePick) -> some View {
        let name = library.tree(id: pick.id).map { MobileTreePresentation.title(for: $0) } ?? "Shaping"
        return List {
            ForEach(ShapingAreaGroup.allCases) { group in
                Section(group.title) {
                    ForEach(group.areas) { area in
                        Button(area.title) {
                            capture(.shaping(pick.id, area))
                        }
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func capture(_ target: PhotoTarget) {
        self.target = target
        if MobilePhotoImport.isCameraAvailable {
            isShowingCamera = true
        } else {
            cameraMissing = true
        }
    }

    private func store(_ image: UIImage) {
        guard let target,
              let jpeg = MobilePhotoImport.jpeg(from: image, fileName: "camera.jpg")
        else { return }
        let saved: ImageAsset?
        switch target {
        case .tree(let id):
            saved = library.addPhoto(to: id, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        case .find(let id):
            saved = library.addPhoto(toFind: id, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        case .pot(let id, let slot):
            saved = library.addPhoto(toPot: id, slot: slot, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        case .soil(let id):
            saved = library.addPhoto(toSoilStock: id, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        case .inventory(let id):
            saved = library.addPhoto(toInventoryItem: id, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        case .seed(let id):
            saved = library.addPhoto(toSeedBatch: id, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        case .shaping(let treeID, let area):
            saved = library.addShapingReferencePhoto(treeID: treeID, area: area, jpegData: jpeg.data, width: jpeg.width, height: jpeg.height, fileName: jpeg.fileName)
        }
        guard saved != nil else { return }
        MobilePhotoImport.saveToCameraRoll(image)
        dismiss()
    }

    private var allTrees: [Tree] {
        library.trees.sorted {
            MobileTreePresentation.title(for: $0)
                .localizedStandardCompare(MobileTreePresentation.title(for: $1)) == .orderedAscending
        }
    }

    private func records(for kind: PhotoKind) -> [PhotoRow] {
        switch kind {
        case .tree, .shaping:
            return []
        case .find:
            return library.yamadoriFinds
                .sorted { $0.yamadoriCode.localizedStandardCompare($1.yamadoriCode) == .orderedAscending }
                .map { find in
                    let name = find.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                    return PhotoRow(
                        id: find.id,
                        title: name.isEmpty ? find.yamadoriCode : name,
                        subtitle: name.isEmpty ? nil : find.yamadoriCode
                    )
                }
        case .pot:
            return library.orderedPots.map { PhotoRow(id: $0.id, title: library.displayName(for: $0)) }
        case .soil:
            return library.soilStockChoices().map { PhotoRow(id: $0.id, title: $0.title) }
        case .inventory:
            return library.orderedInventoryStock.map {
                PhotoRow(id: $0.id, title: $0.name, subtitle: $0.kind.title)
            }
        case .seeds:
            return library.orderedSeedBatches.map { PhotoRow(id: $0.id, title: $0.displayTitle) }
        }
    }

    private func target(for kind: PhotoKind, id: UUID) -> PhotoTarget {
        switch kind {
        case .tree: .tree(id)
        case .find: .find(id)
        case .pot: .pot(id, .identity)
        case .soil: .soil(id)
        case .inventory: .inventory(id)
        case .seeds: .seed(id)
        case .shaping: .shaping(id, .trunk)
        }
    }
}

private enum PhotoKind: String, CaseIterable, Identifiable, Hashable {
    case tree
    case find
    case pot
    case soil
    case inventory
    case seeds
    case shaping

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tree: "Tree"
        case .find: "Yamadori Find"
        case .pot: "Pot"
        case .soil: "Soil"
        case .inventory: "Inventory"
        case .seeds: "Seeds"
        case .shaping: "Shaping"
        }
    }

    var createTitle: String? {
        switch self {
        case .tree: "New Tree"
        case .find: "Add Find"
        case .pot: "New Pot"
        case .inventory: "New Item"
        case .seeds: "New Seed Batch"
        case .soil, .shaping: nil
        }
    }
}

private struct FindTrip: Identifiable {
    var id: UUID
}

private struct PhotoRow: Identifiable {
    var id: UUID
    var title: String
    var subtitle: String?
}

private struct PotPick: Hashable {
    var id: UUID
}

private struct ShapingTreePick: Hashable {
    var id: UUID
}

private enum PhotoTarget {
    case tree(UUID)
    case find(UUID)
    case pot(UUID, DemoLibrary.PotPhotoSlot)
    case soil(UUID)
    case inventory(UUID)
    case seed(UUID)
    case shaping(UUID, ShapingAreaID)
}
