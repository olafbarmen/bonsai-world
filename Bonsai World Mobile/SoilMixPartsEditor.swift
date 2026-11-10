//
//  SoilMixPartsEditor.swift
//  Bonsai World
//
//  Soil mix composition. Same choices as Mac: pick a soil component,
//  then add another row. There is no limit of three.
//

import SwiftUI

struct SoilMixPartDraftLine: Identifiable, Hashable {
    var id: UUID
    var componentID: UUID?
    /// Name kept when a saved part is not in the active component list.
    var fallbackName: String
    var percentageText: String

    init(
        id: UUID = UUID(),
        componentID: UUID? = nil,
        fallbackName: String = "",
        percentageText: String = ""
    ) {
        self.id = id
        self.componentID = componentID
        self.fallbackName = fallbackName
        self.percentageText = percentageText
    }

    static func emptyLine() -> SoilMixPartDraftLine {
        SoilMixPartDraftLine()
    }

    static func from(_ parts: [SoilMixPart], components: [SoilComponent]) -> [SoilMixPartDraftLine] {
        parts.map { part in
            let matchedID = resolvedComponentID(for: part, components: components)
            return SoilMixPartDraftLine(
                id: part.id,
                componentID: matchedID,
                fallbackName: part.componentName,
                percentageText: part.percentage > 0 ? "\(part.percentage)" : ""
            )
        }
    }

    static func toParts(_ lines: [SoilMixPartDraftLine], components: [SoilComponent]) -> [SoilMixPart] {
        lines.compactMap { line in
            guard let componentID = line.componentID else { return nil }
            let catalogName = components.first { $0.id == componentID }?.name
            let name = (catalogName ?? line.fallbackName).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            let pct = Int(line.percentageText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
            return SoilMixPart(
                id: line.id,
                componentID: componentID,
                componentName: name,
                percentage: max(0, min(100, pct))
            )
        }
    }

    static func totalPercentage(of lines: [SoilMixPartDraftLine], components: [SoilComponent]) -> Int {
        toParts(lines, components: components).reduce(0) { $0 + $1.percentage }
    }

    private static func resolvedComponentID(for part: SoilMixPart, components: [SoilComponent]) -> UUID? {
        if components.contains(where: { $0.id == part.componentID }) {
            return part.componentID
        }
        let name = part.componentName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let byName = components.first(where: {
            $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame
        }) {
            return byName.id
        }
        return name.isEmpty ? nil : part.componentID
    }
}

struct SoilMixPartsEditor: View {
    @Binding var lines: [SoilMixPartDraftLine]
    var components: [SoilComponent]

    private var total: Int {
        SoilMixPartDraftLine.totalPercentage(of: lines, components: components)
    }

    var body: some View {
        Section {
            ForEach($lines) { $line in
                HStack(spacing: FaloSpacing.small) {
                    Picker("Component", selection: $line.componentID) {
                        Text("Select Component").tag(Optional<UUID>.none)
                        if let componentID = line.componentID,
                           !components.contains(where: { $0.id == componentID }) {
                            Text(line.fallbackName.isEmpty ? "Component" : line.fallbackName)
                                .tag(Optional(componentID))
                        }
                        ForEach(components) { component in
                            Text(component.name).tag(Optional(component.id))
                        }
                    }
                    .font(FaloTypography.caption)
                    .accessibilityLabel("Component")

                    TextField("%", text: $line.percentageText)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 52)
                        .accessibilityLabel("Percentage")

                    Button(role: .destructive) {
                        lines.removeAll { $0.id == line.id }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Remove component")
                }
            }

            Button {
                lines.append(SoilMixPartDraftLine.emptyLine())
            } label: {
                Label("Add Component", systemImage: "plus")
            }
            .font(FaloTypography.caption.weight(.semibold))
            .accessibilityLabel("Add Component")
        } header: {
            Text("Composition")
        } footer: {
            VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                Button("50 / 25 / 25") {
                    applyFiftyTwentyFivePreset()
                }
                .font(FaloTypography.caption.weight(.semibold))
                .accessibilityLabel("Apply 50 25 25 percentage preset")

                Text(total == 100 ? "Total 100%." : "Total \(total)% — aim for 100%.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(total == 100 ? BonsaiWorldColors.textSecondary : BonsaiWorldColors.textTertiary)
            }
        }
    }

    private func applyFiftyTwentyFivePreset() {
        let percentages = ["50", "25", "25"]
        for index in lines.indices where index < percentages.count {
            lines[index].percentageText = percentages[index]
        }
    }
}
