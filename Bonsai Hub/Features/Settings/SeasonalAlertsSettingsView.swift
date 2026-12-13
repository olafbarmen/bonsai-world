//
//  SeasonalAlertsSettingsView.swift
//  Bonsai World
//
//  My World → Seasonal alerts — checkboxes for built-in (and custom) rows.
//  Uncheck to silence; Add for a grower-written alert.
//

import SwiftUI

struct SeasonalAlertsSettingsView: View {
    @Environment(TreeService.self) private var treeService
    @Environment(UserProfileStore.self) private var profile

    @State private var disabledIDs = SeasonalAlertPreferences.disabledIDs
    @State private var customAlerts = SeasonalAlertPreferences.customAlerts
    @State private var isAdding = false
    @State private var draftTitle = ""
    @State private var draftTip = ""
    @State private var draftGroup: SeasonalAlertTreeGroup = .acerMaples
    @State private var draftPhase = "Late spring"

    private var phaseChoices: [String] {
        (CareCalendarKnowledge.temperateChapters + CareCalendarKnowledge.tropicalChapters)
            .map(\.phase)
    }

    private var rows: [SeasonalAlertDefinition] {
        SeasonalAlertCatalog.builtIn + customAlerts
    }

    var body: some View {
        Form {
            Section {
                Toggle("All seasonal alerts", isOn: allBinding)
                Text("Uncheck a row to hide it from Dashboard Alerts. Alerts show only in the matching Care Calendar phase, and only when you have at least one matching tree.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Alerts") {
                ForEach(rows) { row in
                    Toggle(isOn: binding(for: row.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.title)
                            Text("\(row.group.title) · \(row.phaseLabel)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(.secondary)
                            if !row.tip.isEmpty {
                                Text(row.tip)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(.tertiary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if !row.isBuiltIn {
                                Button("Remove", role: .destructive) {
                                    SeasonalAlertPreferences.removeCustom(id: row.id)
                                    customAlerts = SeasonalAlertPreferences.customAlerts
                                    disabledIDs = SeasonalAlertPreferences.disabledIDs
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
                Button("Add…") {
                    draftTitle = ""
                    draftTip = "Add a Task on individual trees if needed."
                    draftGroup = .acerMaples
                    draftPhase = phaseChoices.first ?? "Late spring"
                    isAdding = true
                }
            }

            Section("Now") {
                let active = SeasonalAlertPreferences.activeAlerts(
                    trees: treeService.trees,
                    garden: profile.defaultGarden
                )
                if active.isEmpty {
                    Text("No seasonal alerts active for today’s phase and your trees.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(active) { item in
                        LabeledContent(item.title, value: "\(item.treeCount)")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Seasonal alerts")
        .sheet(isPresented: $isAdding) {
            addSheet
        }
    }

    private var allBinding: Binding<Bool> {
        Binding(
            get: {
                rows.allSatisfy { !disabledIDs.contains($0.id) }
            },
            set: { on in
                SeasonalAlertPreferences.setAllEnabled(on)
                disabledIDs = SeasonalAlertPreferences.disabledIDs
            }
        )
    }

    private func binding(for id: String) -> Binding<Bool> {
        Binding(
            get: { !disabledIDs.contains(id) },
            set: { on in
                SeasonalAlertPreferences.setEnabled(id, on)
                disabledIDs = SeasonalAlertPreferences.disabledIDs
            }
        )
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $draftTitle)
                TextField("Tip", text: $draftTip, axis: .vertical)
                    .lineLimit(2...4)
                Picker("Tree group", selection: $draftGroup) {
                    ForEach(SeasonalAlertTreeGroup.allCases) { group in
                        Text(group.title).tag(group)
                    }
                }
                Picker("Phase", selection: $draftPhase) {
                    ForEach(phaseChoices, id: \.self) { phase in
                        Text(phase).tag(phase)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add seasonal alert")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isAdding = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !title.isEmpty else { return }
                        let alert = SeasonalAlertDefinition(
                            id: "custom-\(UUID().uuidString)",
                            title: title,
                            tip: draftTip.trimmingCharacters(in: .whitespacesAndNewlines),
                            phases: [draftPhase],
                            group: draftGroup,
                            isBuiltIn: false,
                            handbookChapter: nil,
                            handbookLessonID: nil
                        )
                        SeasonalAlertPreferences.addCustom(alert)
                        customAlerts = SeasonalAlertPreferences.customAlerts
                        isAdding = false
                    }
                    .disabled(draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .frame(minWidth: 420, minHeight: 360)
    }
}

