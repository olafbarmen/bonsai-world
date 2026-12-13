//
//  MobileSeasonalAlertsSettingsView.swift
//  Bonsai World
//
//  My World → Seasonal alerts — same table as Mac (checkboxes + Add).
//

import SwiftUI

struct MobileSeasonalAlertsSettingsView: View {
    @Environment(DemoLibrary.self) private var library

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
        List {
            Section {
                Toggle("All seasonal alerts", isOn: allBinding)
                Text("Uncheck a row to hide it from Alerts. Alerts show only in the matching Care Calendar phase, and only when you have at least one matching tree.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .listRowBackground(BonsaiWorldColors.surface)

            Section("Alerts") {
                ForEach(rows) { row in
                    Toggle(isOn: binding(for: row.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.title)
                                .font(FaloTypography.caption.weight(.semibold))
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text("\(row.group.title) · \(row.phaseLabel)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                            if !row.tip.isEmpty {
                                Text(row.tip)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                            }
                        }
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                    if !row.isBuiltIn {
                        Button("Remove", role: .destructive) {
                            SeasonalAlertPreferences.removeCustom(id: row.id)
                            customAlerts = SeasonalAlertPreferences.customAlerts
                            disabledIDs = SeasonalAlertPreferences.disabledIDs
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
                Button("Add…") {
                    draftTitle = ""
                    draftTip = "Add a Task on individual trees if needed."
                    draftGroup = .acerMaples
                    draftPhase = phaseChoices.first ?? "Late spring"
                    isAdding = true
                }
                .listRowBackground(BonsaiWorldColors.surface)
            }

            Section("Now") {
                let active = SeasonalAlertPreferences.activeAlerts(
                    trees: library.trees,
                    garden: library.defaultGarden
                )
                if active.isEmpty {
                    Text("No seasonal alerts active for today’s phase and your trees.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else {
                    ForEach(active) { item in
                        LabeledContent(item.title) {
                            Text("\(item.treeCount)")
                                .monospacedDigit()
                        }
                        .font(FaloTypography.caption)
                    }
                }
            }
            .listRowBackground(BonsaiWorldColors.surface)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Seasonal alerts")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isAdding) {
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
                .scrollContentBackground(.hidden)
                .background(BonsaiWorldColors.canvas)
                .navigationTitle("Add seasonal alert")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { isAdding = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !title.isEmpty else { return }
                            SeasonalAlertPreferences.addCustom(
                                SeasonalAlertDefinition(
                                    id: "custom-\(UUID().uuidString)",
                                    title: title,
                                    tip: draftTip.trimmingCharacters(in: .whitespacesAndNewlines),
                                    phases: [draftPhase],
                                    group: draftGroup,
                                    isBuiltIn: false,
                                    handbookChapter: nil,
                                    handbookLessonID: nil
                                )
                            )
                            customAlerts = SeasonalAlertPreferences.customAlerts
                            isAdding = false
                        }
                        .disabled(draftTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }
            .tint(BonsaiWorldColors.accent)
            .preferredColorScheme(.light)
        }
    }

    private var allBinding: Binding<Bool> {
        Binding(
            get: { rows.allSatisfy { !disabledIDs.contains($0.id) } },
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
}
