//
//  ShapingEditorView.swift
//  Bonsai World
//
//  Tree Detail → Shaping — Vision, then practical development areas.
//

import SwiftUI

struct ShapingEditorView: View {
    let treeID: UUID

    @Environment(TreeService.self) private var treeService
    @Environment(AppState.self) private var appState
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(ImageService.self) private var imageService

    @State private var shaping = TreeShaping.empty
    @State private var saveTask: Task<Void, Never>?

    private var tree: Tree? {
        treeService.getTree(id: treeID)
    }

    var body: some View {
        FaloAdaptiveDesktopWorkspace(profile: .treeDetail) {
            VStack(alignment: .leading, spacing: ShapingLayout.chapterGap) {
                styleChapter
                visionSection
                shapingSection
            }
        }
        .onAppear {
            loadShaping()
        }
        .onChange(of: treeID) { _, _ in
            loadShaping()
        }
        .onDisappear {
            appState.libraryUndo.closeTreeEdit(treeID)
        }
        .onChange(of: shaping) { _, _ in
            scheduleSave()
        }
        .onChange(of: imageService.presentationRevision) { _, _ in
            syncReferenceImageIDsFromTree()
        }
        .onDisappear {
            saveTask?.cancel()
            persist()
        }
    }

    private var styleChapter: some View {
        HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.small) {
            Text("Current Style")
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)

            Text(styleDisplayName)
                .font(FaloCardTypography.fieldValue)
                .foregroundStyle(tree?.styleID == nil ? .secondary : .primary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Current Style, \(styleDisplayName)")
    }

    private var visionSection: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("Vision")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)

            VisionEditorView(treeID: treeID)
        }
    }

    private var shapingSection: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("Shaping")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)

            ShapingAreasView(treeID: treeID, shaping: $shaping, onReload: loadShaping)
        }
    }

    private var styleDisplayName: String {
        guard let styleID = tree?.styleID,
              let style = referenceData.style(id: styleID) else {
            return FaloDisplayValue.empty
        }
        return style.name
    }

    private func loadShaping() {
        _ = try? treeService.ensureShapingMigrated(treeID: treeID)
        shaping = treeService.shaping(for: treeID)
    }

    /// Keeps local reference strips in sync after Delete This Photo in the image viewer.
    private func syncReferenceImageIDsFromTree() {
        let live = treeService.shaping(for: treeID)
        var updated = shaping
        var changed = false
        for area in ShapingAreaID.allCases {
            var record = updated.record(for: area)
            let liveIDs = live.record(for: area).referenceImageIDs
            guard record.referenceImageIDs != liveIDs else { continue }
            record.referenceImageIDs = liveIDs
            updated.setRecord(record, for: area)
            changed = true
        }
        guard changed else { return }
        saveTask?.cancel()
        shaping = updated
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            persist()
        }
    }

    private func persist() {
        guard let beforeTree = treeService.getTree(id: treeID) else {
            try? treeService.updateShaping(treeID: treeID, shaping: shaping)
            return
        }
        let membership = Set(
            treeService.collections(for: treeID).filter(\.isManual).map(\.id)
        )
        try? treeService.updateShaping(treeID: treeID, shaping: shaping)
        guard let afterTree = treeService.getTree(id: treeID) else { return }
        appState.libraryUndo.noteTreeEdit(
            beforeTree: beforeTree,
            afterTree: afterTree,
            beforeMembership: membership,
            afterMembership: membership
        )
    }
}
