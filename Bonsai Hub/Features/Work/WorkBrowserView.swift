//
//  WorkBrowserView.swift
//  Bonsai World
//
//  Workshop domain (working name) — technical module: Work.
//  Browse Work Types from Reference Data. Logging / batch / templates later.
//  Trees display Work History; they never own registration.
//  Domain terminology: ``WorkingDomainID/workshop``.
//

import SwiftUI

struct WorkBrowserView: View {
    @Environment(AppState.self) private var appState
    @Environment(WorkService.self) private var workService
    @Environment(TreeService.self) private var treeService

    @State private var addWorkTreeID: UUID?

    private var selectedInCareTreeID: UUID? {
        let id = appState.selectedTreeID ?? appState.treeWorkspaceTreeID
        guard let id, treeService.getTree(id: id)?.isInCare == true else { return nil }
        return id
    }

    var body: some View {
        @Bindable var appState = appState

        Group {
            if workService.workTypes.isEmpty {
                ContentUnavailableView(
                    "No Work Types",
                    systemImage: "wrench.and.screwdriver",
                    description: Text("Add Work Types in Settings → Reference Data → Work.")
                )
            } else {
                List(selection: $appState.selectedWorkTypeID) {
                    Section {
                        Text(
                            "This list is Work Types (reference). To register completed care or styling, open a tree in My Trees, then Context Tools → Add Work."
                        )
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .listRowBackground(Color.clear)

                        if let treeID = selectedInCareTreeID {
                            Button("Add Work") {
                                addWorkTreeID = treeID
                            }
                            .listRowBackground(Color.clear)
                        }
                    }

                    ForEach(WorkTypeCategory.allCases) { category in
                        let types = workService.workTypes(in: category)
                        if !types.isEmpty {
                            Section(category.title) {
                                ForEach(types) { workType in
                                    WorkTypeBrowserRow(workType: workType)
                                        .tag(workType.id)
                                        .listRowBackground(
                                            SidebarRowBackground(
                                                isSelected: appState.selectedWorkTypeID == workType.id,
                                                baseFill: BonsaiWorldColors.canvas
                                            )
                                        )
                                }
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
                .faloWarmContentList()
            }
        }
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle(
            "Work",
            helpMessage: "Work Types are reference. To log completed care or styling, open a tree in My Trees, then Context Tools → Add Work."
        )
        .navigationSplitViewColumnWidth(min: 280, ideal: 360, max: 480)
        .sheet(isPresented: Binding(
            get: { addWorkTreeID != nil },
            set: { if !$0 { addWorkTreeID = nil } }
        )) {
            if let treeID = addWorkTreeID {
                AddWorkSheet(treeID: treeID)
            }
        }
    }
}

private struct WorkTypeBrowserRow: View {
    let workType: WorkType

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Text(workType.name)
                .font(FaloTypography.body)
            if !workType.workDescription.isEmpty {
                Text(workType.workDescription)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, FaloSpacing.xSmall)
    }
}
