//
//  MobileFertilizerGuidesView.swift
//  Bonsai World
//

import SwiftUI

struct MobileFertilizerGuidesView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                Text(FertilizerGuides.openingLine)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)

                card(title: "Before you fertilize", excerpt: "What is this tree trying to become?") {
                    Text("What is this tree trying to become?")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    ForEach(FertilizerGuides.stageIntents, id: \.stage) { intent in
                        labeled(intent.stage, intent.action)
                    }
                    Text(FertilizerGuides.lookAtTheTree)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }

                matrix(
                    title: "Fertilizing at a glance",
                    note: FertilizerGuides.rhythmNote,
                    why: FertilizerGuides.glanceWhy,
                    headers: FertilizerGuides.glanceColumnHeaders,
                    rows: FertilizerGuides.glanceRows
                )

                matrix(
                    title: "When does feeding start?",
                    note: nil,
                    why: FertilizerGuides.whenToFeedWhy,
                    headers: ["Action"],
                    rows: FertilizerGuides.whenToFeedRows
                )

                matrix(
                    title: "Species guide",
                    note: FertilizerGuides.startingPointsNote,
                    why: nil,
                    headers: FertilizerGuides.speciesColumnHeaders,
                    rows: FertilizerGuides.speciesRows
                )

                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    Text("Pine — special timing")
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    bulletCard(title: "Single-flush pine", points: FertilizerGuides.pineSingleFlush)
                    bulletCard(title: "Double-flush pine", points: FertilizerGuides.pineDoubleFlush)
                    Text(FertilizerGuides.pineWhy)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }

                matrix(
                    title: "Choosing a fertilizer",
                    note: nil,
                    why: FertilizerGuides.choosingWhy,
                    headers: ["Useful approach"],
                    rows: FertilizerGuides.choosingRows
                )

                card(title: "The bottom line", excerpt: FertilizerGuides.bottomLine) {
                    Text(FertilizerGuides.bottomLine)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }

                Text(FertilizerGuides.inDepthTitle)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(FertilizerGuides.inDepthLead)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                inDepthCards(FertilizerGuides.inDepthStages)

                card(title: "When to start") {
                    if let first = FertilizerGuides.inDepthStartParagraphs.first {
                        Text(first)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    ForEach(FertilizerGuides.inDepthStartSigns, id: \.self) { item in
                        Text("· \(item)")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    ForEach(Array(FertilizerGuides.inDepthStartParagraphs.dropFirst()), id: \.self) { paragraph in
                        Text(paragraph)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                }

                card(title: "When to reduce and stop") {
                    ForEach(FertilizerGuides.inDepthStopParagraphs, id: \.self) { paragraph in
                        Text(paragraph)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                }

                Text("Fertilizer types")
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                inDepthCards(FertilizerGuides.inDepthTypes)

                Text("The tree changes the answer")
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                inDepthCards(FertilizerGuides.inDepthSpecies)

                Text("A simple decision")
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                inDepthCards(FertilizerGuides.inDepthDecision)
                Text(FertilizerGuides.inDepthDecisionClose)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)

                Text("Common mistakes")
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                inDepthCards(FertilizerGuides.inDepthMistakes)

                card(title: "Sources and limits", excerpt: FertilizerGuides.sourceLimits, systemImage: "book.closed") {
                    Text(FertilizerGuides.sourceLimits)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(FertilizerGuides.sources) { source in
                        if let url = URL(string: source.url) {
                            Link(source.title, destination: url)
                                .font(FaloTypography.caption)
                        }
                    }
                }
            }
            .padding(FaloSpacing.large)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Fertilizer Guides")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func matrix(
        title: String,
        note: String?,
        why: String?,
        headers: [String],
        rows: [KnowledgeGuideMatrixRow]
    ) -> some View {
        card(title: title, excerpt: why ?? note ?? "") {
            if let note {
                Text(note)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(row.leading)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    ForEach(Array(row.cells.enumerated()), id: \.offset) { index, cell in
                        let label = index < headers.count ? headers[index] : ""
                        labeled(label, cell)
                    }
                }
            }
            if let why {
                Text(why)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func inDepthCards(_ cards: [FertilizerInDepthCard]) -> some View {
        ForEach(cards) { card in
            self.card(title: card.title, excerpt: card.lead ?? "") {
                if let lead = card.lead, !lead.isEmpty {
                    Text(lead)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
                ForEach(card.paragraphs, id: \.self) { paragraph in
                    Text(paragraph)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                ForEach(card.bullets, id: \.self) { bullet in
                    Text("· \(bullet)")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
            }
        }
    }

    private func bulletCard(title: String, points: [String]) -> some View {
        card(title: title) {
            ForEach(points, id: \.self) { point in
                Text("· \(point)")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
        }
    }

    private func card<Content: View>(
        title: String,
        excerpt: String = "",
        systemImage: String = "leaf.circle",
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                content()
            }
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.xSmall)
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if !excerpt.isEmpty {
                        Text(excerpt)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    private func labeled(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if !label.isEmpty {
                Text(label)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            Text(value)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}
