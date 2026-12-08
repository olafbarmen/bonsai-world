//
//  MobileSeedStratificationView.swift
//  Bonsai World
//

import SwiftUI

struct MobileSeedStratificationView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                Text(SeedStratificationKnowledge.openingQuestion)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)

                prose(title: "Introduction", paragraphs: SeedStratificationKnowledge.introduction)
                prose(title: "What Is Stratification?", paragraphs: SeedStratificationKnowledge.whatIsStratification)

                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    heading("Treatment Types")
                    ForEach(SeedStratificationKnowledge.treatmentCards) { card in
                        cardBlock(title: card.method.title, excerpt: card.summary) {
                            Text(card.summary)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(card.detail)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                }

                cardBlock(
                    title: "Typical Workflow",
                    excerpt: SeedStratificationKnowledge.workflowSteps.first.map { "\($0.id)  \($0.title)" } ?? ""
                ) {
                    ForEach(SeedStratificationKnowledge.workflowSteps) { step in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(step.id)  \(step.title)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(step.note)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    heading("Cold Stratification")
                    cardBlock(title: "At a glance", excerpt: SeedStratificationKnowledge.educationalColdGlanceTemperature) {
                        Text(StratificationMethod.coldMoist.title)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text(SeedStratificationKnowledge.educationalColdGlanceTemperature)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text(SeedStratificationKnowledge.educationalColdGlanceDuration)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        Text("These lines are educational orientation only. Species profiles will supply authoritative ranges with sources.")
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                    }
                    cardBlock(title: "Medium", excerpt: SeedStratificationKnowledge.coldMediumIntro) {
                        Text(SeedStratificationKnowledge.coldMediumIntro)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                        ForEach(SeedStratificationKnowledge.coldMediumExamples, id: \.self) { example in
                            Text("· \(example)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                    }
                    prose(title: "Temperature", paragraphs: SeedStratificationKnowledge.coldTemperatureCopy)
                    prose(title: "Duration", paragraphs: SeedStratificationKnowledge.coldDurationCopy)
                    cardBlock(title: "Monitoring", excerpt: SeedStratificationKnowledge.coldMonitoring.first ?? "") {
                        ForEach(SeedStratificationKnowledge.coldMonitoring, id: \.self) { item in
                            Text("· \(item)")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                    }
                }

                prose(title: "Warm → Cold Treatment", paragraphs: SeedStratificationKnowledge.warmThenColdCopy)
                prose(title: "Scarification", paragraphs: SeedStratificationKnowledge.scarificationCopy)

                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    heading("Common Mistakes")
                    ForEach(SeedStratificationKnowledge.commonMistakes) { mistake in
                        cardBlock(title: mistake.title, excerpt: mistake.detail) {
                            Text(mistake.detail)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                    }
                }

                Text("Recommendations should carry an evidence-quality label. Values without attached sources must not be presented as verified.")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                cardBlock(
                    title: "Sources and limits",
                    excerpt: "General dormancy references; treatment varies by species and seed lot.",
                    systemImage: "book.closed"
                ) {
                    Link("USDA Forest Service — Woody Plant Seed Manual", destination: URL(string: "https://www.fs.usda.gov/nsl/wpsm/")!)
                    Link("NC State Extension — Propagation", destination: URL(string: "https://content.ces.ncsu.edu/extension-gardener-handbook/13-propagation")!)
                    Link("University of Illinois Extension — Seed stratification", destination: URL(string: "https://extension.illinois.edu/blogs/good-growing/2022-01-27-seed-stratification-what-seeds-require-cold-treatment")!)
                    Text("General dormancy references; treatment varies by species and seed lot. Example ranges here are orientation, not a prescription. Species-specific recommendations need their own traceable source. Reviewed 16 November 2026.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                }
            }
            .padding(FaloSpacing.large)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Seed Stratification")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .font(FaloTypography.caption)
            .fontWeight(.semibold)
            .foregroundStyle(BonsaiWorldColors.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    private func prose(title: String, paragraphs: [String]) -> some View {
        cardBlock(title: title, excerpt: paragraphs.first ?? "") {
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
        }
    }

    private func cardBlock<Content: View>(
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
}
