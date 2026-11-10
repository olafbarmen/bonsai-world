//
//  CareSettingsView.swift
//  Bonsai World
//
//  Settings → Care. On/off and dates for automatic tasks.
//  Care pages stay as they are. Not Set on a species date keeps the garden window.
//

import SwiftUI

struct CareSettingsView: View {
    @Environment(AppSettings.self) private var appSettings

    var body: some View {
        let _ = appSettings.careAutomationEpoch
        @Bindable var appSettings = appSettings

        Form {
            datedSection(
                key: CareTaskSystemKind.winterCare.rawValue,
                title: "Winter Care",
                footer: "Activates on this date (through March) or when the night low reaches the frost threshold. Applies to Seasonal trees on Summer placement — Care → Winter Care and Tasks → Winter Care."
            ) {
                Picker("Reminder month", selection: $appSettings.winterCareReminderMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                Picker("Reminder day", selection: $appSettings.winterCareReminderDay) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
                HStack {
                    Text("Frost threshold")
                    Spacer()
                    Text(appSettings.temperatureUnit.formatted(celsius: appSettings.winterCareFrostCelsius))
                        .foregroundStyle(.secondary)
                    Stepper(
                        "",
                        value: $appSettings.winterCareFrostCelsius,
                        in: -10...10,
                        step: 1
                    )
                    .labelsHidden()
                }
            }
            datedSection(
                key: CareTaskSystemKind.springCare.rawValue,
                title: "Spring Care",
                footer: "Date only (no temperature) — spring can warm up and then frost again. Applies to Seasonal trees on Winter placement — Care → Spring Care and Tasks → Spring Care. Default 15 April."
            ) {
                Picker("Reminder month", selection: $appSettings.springCareReminderMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                Picker("Reminder day", selection: $appSettings.springCareReminderDay) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
            }
            datedSection(
                key: CareTaskSystemKind.greenhouseSpringCheck.rawValue,
                title: "Check greenhouse heat / unlock vents",
                footer: "Date only — check heat and unlock vents for Locations set to Greenhouse, Cold Greenhouse, or Polytunnel. Care → Spring Care and Tasks. Default 1 April."
            ) {
                Picker("Reminder month", selection: $appSettings.greenhouseSpringReminderMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(monthName(month)).tag(month)
                    }
                }
                Picker("Reminder day", selection: $appSettings.greenhouseSpringReminderDay) {
                    ForEach(1...28, id: \.self) { day in
                        Text("\(day)").tag(day)
                    }
                }
            }
            datedSection(
                key: CareTaskSystemKind.fertilizerBags.rawValue,
                title: "Replace fertilizer bags",
                footer: "Default 6 weeks. Used by Care → Fertilizing and the “Replace fertilizer bags” Task."
            ) {
                Stepper(
                    value: $appSettings.fertilizerBagsIntervalWeeks,
                    in: 1...26,
                    step: 1
                ) {
                    Text("Replace every \(appSettings.fertilizerBagsIntervalWeeks) week\(appSettings.fertilizerBagsIntervalWeeks == 1 ? "" : "s")")
                }
            }

            toggleOnly("Repotting", key: "repotting")

            optionalDateSection("Pinch candles", key: CareTaskSystemKind.pineCandlePinch.rawValue)
            optionalDateSection("Decandle", key: CareTaskSystemKind.pineDecandle.rawValue)
            optionalDateSection("Pinch maple shoots", key: CareTaskSystemKind.mapleShootPinch.rawValue)
            optionalDateSection("Cut juniper runners", key: CareTaskSystemKind.juniperRunnerCut.rawValue)

            ForEach(SeasonalPrepService.reminders) { reminder in
                fixedDateSection(
                    key: reminder.kind.rawValue,
                    title: reminder.title,
                    defaultMonth: reminder.temperateMonth,
                    defaultDay: reminder.temperateDay
                )
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Care")
        .padding(FaloSpacing.xLarge)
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
            if CareAutomationStore.isOn(key) {
                controls()
            }
        } footer: {
            Text(footer)
        }
    }

    @ViewBuilder
    private func toggleOnly(_ title: String, key: String) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
        }
    }

    @ViewBuilder
    private func optionalDateSection(_ title: String, key: String) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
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
    private func fixedDateSection(key: String, title: String, defaultMonth: Int, defaultDay: Int) -> some View {
        Section {
            Toggle(title, isOn: enabledBinding(key))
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
                appSettings.noteCareAutomation()
            }
        )
    }

    private func optionalMonthBinding(_ key: String) -> Binding<Int?> {
        Binding(
            get: { CareAutomationStore.optionalMonth(key) },
            set: { month in
                CareAutomationStore.setOptionalMonth(key, month)
                appSettings.noteCareAutomation()
            }
        )
    }

    private func optionalDayBinding(_ key: String) -> Binding<Int?> {
        Binding(
            get: { CareAutomationStore.optionalDay(key) },
            set: { day in
                CareAutomationStore.setOptionalDay(key, day)
                appSettings.noteCareAutomation()
            }
        )
    }

    private func monthBinding(_ key: String, default fallback: Int) -> Binding<Int> {
        Binding(
            get: { CareAutomationStore.month(key, default: fallback) },
            set: { month in
                CareAutomationStore.setMonth(key, month)
                appSettings.noteCareAutomation()
            }
        )
    }

    private func dayBinding(_ key: String, default fallback: Int) -> Binding<Int> {
        Binding(
            get: { CareAutomationStore.day(key, default: fallback) },
            set: { day in
                CareAutomationStore.setDay(key, day)
                appSettings.noteCareAutomation()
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
