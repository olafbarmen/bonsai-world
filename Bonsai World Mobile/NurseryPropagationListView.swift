//
//  NurseryPropagationListView.swift
//  Bonsai World
//
//  Field Cuttings / Air Layers list — Mac NurseryPropagationListView titles.
//

import SwiftUI

struct NurseryPropagationListView: View {
    @Environment(DemoLibrary.self) private var library

    let kind: NurseryPropagationKind
    var onOpenProject: ((UUID) -> Void)? = nil

    @State private var isShowingNew = false
    @State private var pendingCreatedID: UUID?
    @State private var projectPendingDelete: UUID?
    @State private var confirmDelete = false

    private var active: [NurseryPropagationProject] {
        library.nurseryPropagationProjects(kind: kind).filter(\.isActive)
    }

    private var archived: [NurseryPropagationProject] {
        library.nurseryPropagationProjects(kind: kind).filter { !$0.isActive }
    }

    var body: some View {
        Group {
            if library.nurseryPropagationProjects(kind: kind).isEmpty {
                ContentUnavailableView {
                    Label("Empty", systemImage: kind.systemImage)
                } description: {
                    Text("No active \(kind.title.lowercased()). Create a project to start.")
                } actions: {
                    Button("New \(kind.singularTitle)") {
                        isShowingNew = true
                    }
                    .accessibilityLabel("New \(kind.singularTitle)")
                }
            } else {
                projectList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: kind.title,
                    message: "\(kind.title) in the nursery. Open a project for stage, photos, and notes. New \(kind.singularTitle) starts one."
                )
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("New \(kind.singularTitle)") {
                    isShowingNew = true
                }
                .accessibilityLabel("New \(kind.singularTitle)")
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedID {
                pendingCreatedID = nil
                onOpenProject?(id)
            }
        }) {
            NewNurseryPropagationView(kind: kind) { id in
                pendingCreatedID = id
            }
        }
        .confirmationDialog(
            "Delete this \(kind.singularTitle.lowercased())?",
            isPresented: $confirmDelete,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let id = projectPendingDelete {
                    library.deleteNurseryPropagationProject(id: id)
                }
                projectPendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                projectPendingDelete = nil
            }
        }
    }

    private var projectList: some View {
        List {
            Section("Active Projects") {
                if active.isEmpty {
                    Text("No active \(kind.title.lowercased()).")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(active) { project in
                        projectLink(project)
                    }
                }
            }

            if !archived.isEmpty {
                Section("Completed & Archived") {
                    ForEach(archived) { project in
                        projectLink(project)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    private func projectLink(_ project: NurseryPropagationProject) -> some View {
        NavigationLink(value: MobileRoute.nurseryPropagationProject(project.id)) {
            MobileBrowseCard(
                title: project.botanicalName.isEmpty ? project.projectCode : project.botanicalName,
                subtitle: project.projectCode,
                detail: "\(project.stage.title(for: project.kind)) · Quantity \(project.quantity)",
                imageID: project.imageIDs.last,
                placeholderSystemImage: project.kind.systemImage
            )
        }
        .mobileTreeListRow()
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) {
                projectPendingDelete = project.id
                confirmDelete = true
            }
        }
        .accessibilityLabel(project.botanicalName)
    }
}

#Preview {
    NavigationStack {
        NurseryPropagationListView(kind: .cutting)
    }
    .environment(DemoLibrary.preview)
}
