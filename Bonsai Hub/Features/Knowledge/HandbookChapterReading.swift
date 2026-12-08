//
//  HandbookChapterReading.swift
//  Bonsai World
//
//  The Design Guidelines reading page, used by every other handbook chapter.
//

import SwiftUI

struct HandbookReadingCallout: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var body: String
}

struct HandbookReadingFigure: Identifiable, Hashable, Sendable {
    var id: String
    var assetName: String
    var caption: String
    var sourceURL: String?
    var licenseURL: String?
}

struct HandbookReadingBlock: Identifiable, Hashable, Sendable {
    var id: String
    var heading: String
    var paragraphs: [String]
    var bullets: [String]
    var callouts: [HandbookReadingCallout]
    var figures: [HandbookReadingFigure] = []
    var showsSeasonalRhythm: Bool = false
    var opensFertilizerGuides: Bool = false
}

struct HandbookReadingLesson: Identifiable, Hashable, Sendable {
    var id: String
    var number: Int
    var title: String
    var summary: String
    var blocks: [HandbookReadingBlock]
}

struct HandbookChapterReading: View {
    var libraryTitle: String = "Bonsai Handbook"
    let chapterTitle: String
    let systemImage: String
    let openingLine: String
    let disclaimer: String
    let lessons: [HandbookReadingLesson]
    var pinsLeadImageAboveList: Bool = false
    var articleInCard: Bool = false
    @Binding var selectedLessonID: String?

    @Environment(AppState.self) private var appState

    private var selectedLesson: HandbookReadingLesson? {
        if let selectedLessonID, let match = lessons.first(where: { $0.id == selectedLessonID }) {
            return match
        }
        return lessons.first
    }

    var body: some View {
        HSplitView {
            lessonColumn
                .frame(minWidth: 280, idealWidth: 340, maxWidth: 420)
            Group {
                if let selectedLesson {
                    HandbookLessonArticle(
                        libraryTitle: libraryTitle,
                        chapterTitle: chapterTitle,
                        systemImage: systemImage,
                        openingLine: openingLine,
                        disclaimer: disclaimer,
                        lesson: selectedLesson,
                        otherLessons: lessons.filter { $0.id != selectedLesson.id },
                        showsLeadImage: !pinsLeadImageAboveList,
                        showsSiblingLessons: !pinsLeadImageAboveList,
                        articleInCard: articleInCard
                    )
                }
            }
            .frame(minWidth: 520)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var lessonColumn: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            if !pinsLeadImageAboveList {
                Text(chapterTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.top, FaloSpacing.medium)
            }

            ScrollView {
                LazyVStack(spacing: pinsLeadImageAboveList ? 0 : 2) {
                    ForEach(lessons) { lesson in
                        lessonRow(lesson, showsDivider: pinsLeadImageAboveList && lesson.id != lessons.last?.id)
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.top, pinsLeadImageAboveList ? FaloSpacing.small : 0)
                .padding(.bottom, pinsLeadImageAboveList ? FaloSpacing.small : FaloSpacing.medium)
                .background {
                    if pinsLeadImageAboveList {
                        RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous)
                            .fill(BonsaiWorldColors.raisedSurface)
                    }
                }
            }
            .padding(.horizontal, pinsLeadImageAboveList ? FaloSpacing.medium : 0)
            .padding(.top, pinsLeadImageAboveList ? FaloSpacing.medium : 0)
            .padding(.bottom, pinsLeadImageAboveList ? FaloSpacing.medium : 0)
        }
        .faloScrollSurface()
    }

    private func lessonRow(_ lesson: HandbookReadingLesson, showsDivider: Bool) -> some View {
        let selected = selectedLesson?.id == lesson.id
        return Button {
            selectedLessonID = lesson.id
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
                    .frame(width: 18, height: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(handbookNumberedTitle(lesson.number, lesson.title))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(2)
                    Text(lesson.summary)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(FaloSpacing.small)
            .background(
                selected ? BonsaiWorldColors.accentSubtle : Color.clear,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(BonsaiWorldColors.border.opacity(0.55))
                        .frame(height: 1)
                        .padding(.leading, FaloSpacing.small)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(handbookNumberedTitle(lesson.number, lesson.title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct HandbookArticleCard: ViewModifier {
    var enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.faloRaisedSurface()
        } else {
            content
        }
    }
}

struct HandbookCollapseBox<Content: View>: View {
    let title: String
    var excerpt: String = ""
    var systemImage: String = "book.closed"
    @ViewBuilder var content: () -> Content

    var body: some View {
        DisclosureGroup {
            content()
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
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }
}

private struct HandbookLessonArticle: View {
    let libraryTitle: String
    let chapterTitle: String
    let systemImage: String
    let openingLine: String
    let disclaimer: String
    let lesson: HandbookReadingLesson
    let otherLessons: [HandbookReadingLesson]
    var showsLeadImage: Bool = true
    var showsSiblingLessons: Bool = true
    var articleInCard: Bool = false

    @Environment(AppState.self) private var appState

    private var glanceLines: [String] {
        let bullets = lesson.blocks.first?.bullets.prefix(4) ?? []
        if !bullets.isEmpty { return Array(bullets) }
        if openingLine.isEmpty { return [] }
        return [openingLine]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                header
                if let first = lesson.blocks.first {
                    lead(first)
                    blockDetails(
                        first,
                        shownParagraphs: lesson.number == 1 ? 1 : first.paragraphs.count
                    )
                }
                disclosures
                sourceLine
            }
            .padding(FaloSpacing.large)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(HandbookArticleCard(enabled: articleInCard))
            .padding(articleInCard ? FaloSpacing.medium : 0)
        }
        .faloScrollSurface()
        .faloWorkspaceCanvas()
        .padding(articleInCard ? 0 : FaloSpacing.medium)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: FaloSpacing.large) {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                HStack(spacing: FaloSpacing.xSmall) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 11, weight: .semibold))
                    Text(libraryTitle)
                    Text("›")
                    Text(chapterTitle)
                }
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

                Text(chapterTitle.uppercased())
                    .font(FaloCardTypography.sectionTitle)
                    .tracking(FaloCardTypography.sectionTitleTracking)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                Text(handbookNumberedTitle(lesson.number, lesson.title))
                    .font(showsSiblingLessons ? FaloTypography.greeting : .system(size: 40, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text(lesson.summary)
                    .font(showsSiblingLessons ? FaloTypography.body : .system(size: 20, weight: .semibold))
                    .foregroundStyle(showsSiblingLessons ? BonsaiWorldColors.textSecondary : BonsaiWorldColors.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if !glanceLines.isEmpty {
                glance
                    .frame(width: 260)
            }
        }
    }

    private var glance: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("At a glance")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            ForEach(Array(glanceLines.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: FaloSpacing.xSmall) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .padding(.top, 2)
                    Text(line)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BonsaiWorldColors.accentSubtle, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
    }

    @ViewBuilder
    private func lead(_ block: HandbookReadingBlock) -> some View {
        let opening = block.paragraphs.first
        if lesson.number == 1 {
            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                if showsLeadImage {
                    Image("FaloBonsaiWash")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 168, height: 210)
                        .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                        }
                        .accessibilityLabel("Bonsai")
                }
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    Text(block.heading)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if let opening {
                        Text(opening)
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                Text(block.heading)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                ForEach(Array(block.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var disclosures: some View {
        VStack(spacing: FaloSpacing.small) {
            if lesson.blocks.count > 1 {
                ForEach(Array(lesson.blocks.dropFirst())) { block in
                    disclosure(title: block.heading, excerpt: block.paragraphs.first ?? "", symbol: systemImage) {
                        blockDetails(block, shownParagraphs: 0)
                    }
                }
            }
            if showsSiblingLessons {
                ForEach(otherLessons) { other in
                    disclosure(title: other.title, excerpt: other.summary, symbol: systemImage) {
                        VStack(alignment: .leading, spacing: FaloSpacing.large) {
                            ForEach(other.blocks) { block in
                                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                                    Text(block.heading)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                                    blockDetails(block, shownParagraphs: 0)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func disclosure<Content: View>(
        title: String,
        excerpt: String,
        symbol: String,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        DisclosureGroup {
            content()
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.xSmall)
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: symbol)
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
            }
        }
        .padding(FaloSpacing.medium)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }

    @ViewBuilder
    private func blockDetails(_ block: HandbookReadingBlock, shownParagraphs: Int) -> some View {
        let paragraphs = Array(block.paragraphs.dropFirst(shownParagraphs))
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            if block.showsSeasonalRhythm {
                SeasonalRhythmDiagram()
            }
            ForEach(block.figures) { figure in
                HandbookFigureView(figure: figure)
            }
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !block.bullets.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    ForEach(Array(block.bullets.enumerated()), id: \.offset) { _, bullet in
                        Text("• \(bullet)")
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            ForEach(block.callouts) { callout in
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(callout.title)
                        .font(FaloCardTypography.fieldLabel)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text(callout.body)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if block.opensFertilizerGuides {
                Button("Open Fertilizer Guides") {
                    appState.selectSection(.knowledgeFertilizerGuides)
                }
                .buttonStyle(.borderless)
                .font(FaloTypography.caption)
            }
        }
    }

    private var sourceLine: some View {
        HStack(alignment: .top, spacing: FaloSpacing.small) {
            Image(systemName: "book.closed")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textTertiary)
            Text(disclaimer)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, FaloSpacing.small)
    }
}

private struct HandbookFigureView: View {
    let figure: HandbookReadingFigure

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
            Color.clear
                .aspectRatio(3.0 / 2.0, contentMode: .fit)
                .overlay {
                    Image(figure.assetName)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                .accessibilityLabel(figure.caption)
            Text(figure.caption)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            HStack(spacing: FaloSpacing.medium) {
                if let sourceURL = figure.sourceURL, let url = URL(string: sourceURL) {
                    Link("Image source", destination: url)
                }
                if let licenseURL = figure.licenseURL, let url = URL(string: licenseURL) {
                    Link("License", destination: url)
                }
            }
            .font(FaloTypography.caption)
        }
    }
}

private struct SeasonalRhythmStage: Identifiable {
    let id: Int
    let title: String
    let symbol: String
    let note: String
}

private struct SeasonalRhythmDiagram: View {
    private let columns = [GridItem(.adaptive(minimum: 150), spacing: FaloSpacing.small)]
    private let stages = [
        SeasonalRhythmStage(id: 1, title: "Bud break", symbol: "circle.lefthalf.filled", note: "Notice the first growth and compare it with the tree’s usual pattern."),
        SeasonalRhythmStage(id: 2, title: "Active growth", symbol: "leaf.fill", note: "Growth and water use may rise; watch the tree and the weather."),
        SeasonalRhythmStage(id: 3, title: "Growth slows", symbol: "leaf", note: "Look for maturing growth and the tree’s seasonal cues."),
        SeasonalRhythmStage(id: 4, title: "Rest or reduced growth", symbol: "moon.zzz.fill", note: "Many temperate species rest; protection and watering still depend on species and conditions.")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("ONE TEMPERATE GROWTH RHYTHM")
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            LazyVGrid(columns: columns, alignment: .leading, spacing: FaloSpacing.small) {
                ForEach(stages) { stage in
                    HStack(alignment: .top, spacing: FaloSpacing.small) {
                        Image(systemName: stage.symbol)
                            .font(FaloTypography.body)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            Text("\(stage.id). \(stage.title)")
                                .font(FaloTypography.body)
                                .fontWeight(.semibold)
                            Text(stage.note)
                                .font(FaloTypography.caption)
                        }
                    }
                    .padding(FaloSpacing.medium)
                    .frame(maxWidth: .infinity, minHeight: 94, alignment: .topLeading)
                    .background(BonsaiWorldColors.surface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }

            Text("This is an illustrative temperate pattern, not a fixed calendar. Tropical and subtropical species, local climate and individual tree condition can follow a different rhythm.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
        .padding(.vertical, FaloSpacing.small)
    }
}

// MARK: - Existing lessons → reading page

private protocol HandbookSectionSource {
    var id: String { get }
    var heading: String { get }
    var paragraphs: [String] { get }
    var bullets: [String] { get }
    var handbookCallouts: [HandbookReadingCallout] { get }
    var handbookFigures: [HandbookReadingFigure] { get }
    var showsSeasonalRhythm: Bool { get }
}

extension HandbookSectionSource {
    var handbookFigures: [HandbookReadingFigure] { [] }
    var showsSeasonalRhythm: Bool { false }
}

extension HandbookReadingBlock {
    fileprivate init(section: some HandbookSectionSource) {
        self.init(
            id: section.id,
            heading: section.heading,
            paragraphs: section.paragraphs,
            bullets: section.bullets,
            callouts: section.handbookCallouts,
            figures: section.handbookFigures,
            showsSeasonalRhythm: section.showsSeasonalRhythm
        )
    }
}

private func handbookReadingLesson(
    id: String,
    number: Int,
    title: String,
    summary: String,
    sections: [some HandbookSectionSource]
) -> HandbookReadingLesson {
    HandbookReadingLesson(
        id: id,
        number: number,
        title: title,
        summary: summary,
        blocks: sections.map { HandbookReadingBlock(section: $0) }
    )
}

extension FormsStylesSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension FormsStylesLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension ArtistrySection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension ArtistryLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension MaterialKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension MaterialKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension PruningKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension PruningKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension WiringKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension WiringKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension RepottingKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension RepottingKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        var lesson = handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
        if opensFertilizerGuides, let index = lesson.blocks.firstIndex(where: { $0.id == "fertilizing" }) {
            lesson.blocks[index].opensFertilizerGuides = true
        }
        return lesson
    }
}

extension WateringKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension WateringKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension PotKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension PotKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension AirPruningKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension AirPruningKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension DisplayKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension DisplayKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension SoilKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension SoilKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension FertilizingKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension FertilizingKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        var lesson = handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
        if opensFertilizerGuides, let last = lesson.blocks.indices.last {
            lesson.blocks[last].opensFertilizerGuides = true
        }
        return lesson
    }
}

extension PropagationSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension PropagationLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension AirLayeringKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension AirLayeringKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension ToolsKnowledgeSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension ToolsKnowledgeLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension DeadwoodSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension DeadwoodLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension AdvancedTechniquesSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension AdvancedTechniquesLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension CollectionManagementSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
}
extension CollectionManagementLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension TreeHealthSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
    var handbookFigures: [HandbookReadingFigure] {
        figures.map {
            HandbookReadingFigure(
                id: $0.id,
                assetName: $0.assetName,
                caption: $0.caption,
                sourceURL: $0.sourceURL,
                licenseURL: $0.licenseURL
            )
        }
    }
}
extension TreeHealthLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}

extension SeasonalCareSection: HandbookSectionSource {
    var handbookCallouts: [HandbookReadingCallout] {
        callouts.map { HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.body) }
    }
    var showsSeasonalRhythm: Bool { id == "year" }
}
extension SeasonalCareLesson {
    var handbookReading: HandbookReadingLesson {
        handbookReadingLesson(id: id, number: number, title: title, summary: summary, sections: sections)
    }
}
