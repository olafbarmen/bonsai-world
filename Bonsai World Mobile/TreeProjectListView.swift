//
//  TreeProjectListView.swift
//  Bonsai World
//
//  Design / forest Projects list — Mac Projects workspace status filter.
//

import SwiftUI

struct TreeProjectListView: View {
    @Environment(DemoLibrary.self) private var library

    var onOpenProject: ((UUID) -> Void)? = nil

    @State private var statusFilter: TreeProjectStatus = .active
    @State private var isShowingNew = false
    @State private var pendingCreatedID: UUID?

    private var filtered: [TreeProject] {
        library.orderedTreeProjects(status: statusFilter)
    }

    var body: some View {
        Group {
            if library.treeProjects.isEmpty {
                ContentUnavailableView {
                    Label("Empty", systemImage: "rectangle.stack")
                } description: {
                    Text("No projects yet. Create a project to plan design work.")
                } actions: {
                    Button("New Project") { isShowingNew = true }
                }
            } else {
                projectList
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Projects")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                MobileContextualHelpButton(
                    title: "Projects",
                    message: "Tree projects in progress. Open a project for steps, photos, and linked trees. New Project adds one."
                )
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Project") { isShowingNew = true }
                    .accessibilityLabel("New Project")
            }
        }
        .sheet(isPresented: $isShowingNew, onDismiss: {
            if let id = pendingCreatedID {
                pendingCreatedID = nil
                onOpenProject?(id)
            }
        }) {
            NewTreeProjectView { id in
                pendingCreatedID = id
            }
        }
    }

    private var projectList: some View {
        List {
            Section {
                Picker("Status", selection: $statusFilter) {
                    ForEach(TreeProjectStatus.allCases) { status in
                        Text(status.title).tag(status)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(BonsaiWorldColors.canvas)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            }

            Section {
                if filtered.isEmpty {
                    Text("No \(statusFilter.title.lowercased()) projects.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(BonsaiWorldColors.surface)
                } else {
                    ForEach(filtered) { project in
                        NavigationLink(value: MobileRoute.treeProject(project.id)) {
                            MobileBrowseCard(
                                title: project.displayTitle,
                                subtitle: projectListSubtitle(project),
                                detail: projectListDetail(project),
                                imageID: project.heroImageID,
                                placeholderSystemImage: "rectangle.stack"
                            )
                        }
                        .mobileTreeListRow()
                        .accessibilityLabel(project.displayTitle)
                    }
                }
            } header: {
                Text(statusFilter.title)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
    }

    private func projectListSubtitle(_ project: TreeProject) -> String {
        if !project.projectCode.isEmpty { return project.projectCode }
        return project.status.title
    }

    private func projectListDetail(_ project: TreeProject) -> String {
        let style = library.orderedStyles.first { $0.id == project.styleID }?.name
        let trees = project.treeIDs.count
        let done = project.planSteps.filter { $0.status == .done }.count
        let steps = project.planSteps.count
        var parts: [String] = []
        if let style, !style.isEmpty { parts.append(style) }
        if trees > 0 {
            parts.append(trees == 1 ? "1 tree" : "\(trees) trees")
        }
        if steps > 0 {
            parts.append("\(done)/\(steps) steps")
        }
        if parts.isEmpty { return project.status.title }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    NavigationStack {
        TreeProjectListView()
    }
    .environment(DemoLibrary.preview)
}
