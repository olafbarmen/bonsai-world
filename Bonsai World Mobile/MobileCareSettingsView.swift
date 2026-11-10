//
//  MobileCareSettingsView.swift
//  Bonsai World
//
//  Settings → Care. Same automatic tasks as Mac.
//  Not Set on a species date keeps the garden window.
//

import SwiftUI

struct MobileCareSettingsView: View {
    @Environment(DemoLibrary.self) private var library
    @Bindable private var prefs = MobileRegionalPreferences.shared
    @State private var revision = 0

    var body: some View {
        let _ = revision
        Form {
            datedSection(
                key: CareTaskSystemKind.winterCare.rawValue,
                title: "Winter Care",
                footer: "Activates on this date (through March) or when the night low reaches the frost threshold. Applies to Seasonal trees on Summer placement."
            ) {
                Picker("Reminder month", selection: $prefs.winterCareReminderMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                .onChange(of: prefs.winterCareReminderMonth) { _, _ in library.applyCareAutomationSettings() }
                Picker("Reminder day", selection: $prefs.winterCareReminderDay) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
                .onChange(of: prefs.winterCareReminderDay) { _, _ in library.applyCareAutomationSettings() }
                HStack {
                    Text("Frost threshold")
                    Spacer()
                    Text(prefs.temperatureUnit.formatted(celsius: prefs.winterCareFrostCelsius))
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Stepper("", value: $prefs.winterCareFrostCelsius, in: -10...10, step: 1)
                        .labelsHidden()
                }
                .onChange(of: prefs.winterCareFrostCelsius) { _, _ in library.applyCareAutomationSettings() }
            }
            datedSection(
                key: CareTaskSystemKind.springCare.rawValue,
                title: "Spring Care",
                footer: "Date only (no temperature). Applies to Seasonal trees on Winter placement. Default 15 April."
            ) {
                Picker("Reminder month", selection: $prefs.springCareReminderMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                .onChange(of: prefs.springCareReminderMonth) { _, _ in library.applyCareAutomationSettings() }
                Picker("Reminder day", selection: $prefs.springCareReminderDay) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
                .onChange(of: prefs.springCareReminderDay) { _, _ in library.applyCareAutomationSettings() }
            }
            datedSection(
                key: CareTaskSystemKind.greenhouseSpringCheck.rawValue,
                title: "Check greenhouse heat / unlock vents",
                footer: "Date only — check heat and unlock vents for Greenhouse, Cold Greenhouse, or Polytunnel. Default 1 April."
            ) {
                Picker("Reminder month", selection: $prefs.greenhouseSpringReminderMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                .onChange(of: prefs.greenhouseSpringReminderMonth) { _, _ in library.applyCareAutomationSettings() }
                Picker("Reminder day", selection: $prefs.greenhouseSpringReminderDay) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
                .onChange(of: prefs.greenhouseSpringReminderDay) { _, _ in library.applyCareAutomationSettings() }
            }
            datedSection(
                key: CareTaskSystemKind.fertilizerBags.rawValue,
                title: "Replace fertilizer bags",
                footer: "Default 6 weeks. Used by Care → Fertilizing and the “Replace fertilizer bags” Task."
            ) {
                Stepper(value: $prefs.fertilizerBagsIntervalWeeks, in: 1...26, step: 1) {
                    Text("Replace every \(prefs.fertilizerBagsIntervalWeeks) week\(prefs.fertilizerBagsIntervalWeeks == 1 ? "" : "s")")
                }
                .onChange(of: prefs.fertilizerBagsIntervalWeeks) { _, _ in library.applyCareAutomationSettings() }
            }

            toggleOnly("Repotting", key: "repotting")

            optionalDateSection("Pinch candles", key: CareTaskSystemKind.pineCandlePinch.rawValue)
            optionalDateSection("Decandle", key: CareTaskSystemKind.pineDecandle.rawValue)
            optionalDateSection("Pinch maple shoots", key: CareTaskSystemKind.mapleShootPinch.rawValue)
            optionalDateSection("Cut juniper runners", key: CareTaskSystemKind.juniperRunnerCut.rawValue)

            fixedDateSection("Check soil and pots", key: CareTaskLibraryInventoryKind.seasonalSoilAndPots.rawValue, defaultMonth: 2, defaultDay: 15)
            fixedDateSection("Check mesh and tie-wire", key: CareTaskLibraryInventoryKind.seasonalMeshAndTieWire.rawValue, defaultMonth: 2, defaultDay: 15)
            fixedDateSection("Check fertilizer stock", key: CareTaskLibraryInventoryKind.seasonalFertilizer.rawValue, defaultMonth: 4, defaultDay: 1)
            fixedDateSection("Check winter protection", key: CareTaskLibraryInventoryKind.seasonalWinterProtection.rawValue, defaultMonth: 9, defaultDay: 15)
            fixedDateSection("Check wire on trees", key: CareTaskLibraryInventoryKind.seasonalSpringWireCheck.rawValue, defaultMonth: 4, defaultDay: 15)
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Care")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func datedSection<Controls: View>(
        key: String,
        title: String,
        footer: String,
        @ViewBuilder controls: () -> Controls
    ) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
                .font(FaloTypography.caption)
            if CareAutomationStore.isOn(key) {
                controls()
            }
        } footer: {
            Text(footer)
                .font(FaloTypography.caption)
        }
    }

    @ViewBuilder
    private func toggleOnly(_ title: String, key: String) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
                .font(FaloTypography.caption)
        }
    }

    @ViewBuilder
    private func optionalDateSection(_ title: String, key: String) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
                .font(FaloTypography.caption)
            if CareAutomationStore.isOn(key) {
                Picker("Reminder month", selection: optionalMonthBinding(key)) {
                    Text("Not Set").tag(Optional<Int>.none)
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(Optional(month))
                    }
                }
                Picker("Reminder day", selection: optionalDayBinding(key)) {
                    Text("Not Set").tag(Optional<Int>.none)
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(Optional(day))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func fixedDateSection(_ title: String, key: String, defaultMonth: Int, defaultDay: Int) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
                .font(FaloTypography.caption)
            if CareAutomationStore.isOn(key) {
                Picker("Reminder month", selection: monthBinding(key, default: defaultMonth)) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                Picker("Reminder day", selection: dayBinding(key, default: defaultDay)) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
            }
        }
    }

    private func enabledBinding(_ key: String) -> Binding<Bool> {
        Binding(
            get: { CareAutomationStore.isOn(key) },
            set: { on in
                CareAutomationStore.setOn(key, on)
                revision += 1
                library.applyCareAutomationSettings()
            }
        )
    }

    private func optionalMonthBinding(_ key: String) -> Binding<Int?> {
        Binding(
            get: { CareAutomationStore.optionalMonth(key) },
            set: { month in
                CareAutomationStore.setOptionalMonth(key, month)
                revision += 1
                library.applyCareAutomationSettings()
            }
        )
    }

    private func optionalDayBinding(_ key: String) -> Binding<Int?> {
        Binding(
            get: { CareAutomationStore.optionalDay(key) },
            set: { day in
                CareAutomationStore.setOptionalDay(key, day)
                revision += 1
                library.applyCareAutomationSettings()
            }
        )
    }

    private func monthBinding(_ key: String, default fallback: Int) -> Binding<Int> {
        Binding(
            get: { CareAutomationStore.month(key, default: fallback) },
            set: { month in
                CareAutomationStore.setMonth(key, month)
                revision += 1
                library.applyCareAutomationSettings()
            }
        )
    }

    private func dayBinding(_ key: String, default fallback: Int) -> Binding<Int> {
        Binding(
            get: { CareAutomationStore.day(key, default: fallback) },
            set: { day in
                CareAutomationStore.setDay(key, day)
                revision += 1
                library.applyCareAutomationSettings()
            }
        )
    }

    private func monthName(_ month: Int) -> String {
        var components = DateComponents()
        components.month = month
        components.day = 1
        components.year = 2000
        guard let date = Calendar.current.date(from: components) else { return "\(month)" }
        return date.formatted(.dateTime.month(.wide))
    }
}
