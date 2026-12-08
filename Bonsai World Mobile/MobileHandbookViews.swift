//
//  MobileHandbookViews.swift
//  Bonsai World
//

import SwiftUI

struct MobileHandbookChapterListView: View {
    @State private var searchText = ""

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var searchHits: [HandbookSearchHit] {
        HandbookSearch.hits(matching: trimmedSearch)
    }

    var body: some View {
        List {
            if trimmedSearch.isEmpty {
                Section("Chapters") {
                    ForEach(BonsaiHandbookChapter.allCases) { chapter in
                        NavigationLink(value: MobileRoute.handbookChapter(chapter)) {
                            Label(chapter.title, systemImage: chapter.systemImage)
                        }
                        .listRowBackground(BonsaiWorldColors.surface)
                    }
                }
            } else if searchHits.isEmpty {
                ContentUnavailableView(
                    "No handbook topics match that search.",
                    systemImage: "magnifyingglass"
                )
            } else {
                ForEach(searchHits) { hit in
                    NavigationLink(
                        value: MobileRoute.handbookLesson(
                            hit.topic.chapter,
                            MobileHandbookCatalog.lessonID(for: hit.topic)
                        )
                    ) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hit.numberedTitle)
                                .font(FaloTypography.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(hit.chapterTitle)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }
                    }
                    .listRowBackground(BonsaiWorldColors.surface)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .searchable(text: $searchText, prompt: "Search")
        .navigationTitle("Bonsai Handbook")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MobileHandbookLessonListView: View {
    let chapter: BonsaiHandbookChapter

    private var lessons: [MobileHandbookLesson] {
        MobileHandbookCatalog.lessons(for: chapter)
    }

    var body: some View {
        List(lessons) { lesson in
            NavigationLink(value: MobileRoute.handbookLesson(chapter, lesson.id)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(lesson.numberedTitle)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    if !lesson.summary.isEmpty {
                        Text(lesson.summary)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .lineLimit(2)
                    }
                }
                .padding(.vertical, FaloSpacing.xSmall)
            }
            .listRowBackground(BonsaiWorldColors.surface)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle(chapter.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MobileHandbookLessonView: View {
    let chapter: BonsaiHandbookChapter
    let lessonID: String

    private var lesson: MobileHandbookLesson? {
        MobileHandbookCatalog.lesson(chapter: chapter, id: lessonID)
    }

    var body: some View {
        Group {
            if let lesson {
                ScrollView {
                    VStack(alignment: .leading, spacing: FaloSpacing.xLarge) {
                        Text(lesson.numberedTitle)
                            .font(FaloTypography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .accessibilityAddTraits(.isHeader)

                        if !lesson.summary.isEmpty {
                            Text(lesson.summary)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                        }

                        ForEach(lesson.sections) { section in
                            sectionBlock(section, suppressHeading: lesson.title)
                        }

                        siblingBoxes(excluding: lesson.id)
                    }
                    .padding(FaloSpacing.large)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(BonsaiWorldColors.canvas)
                .navigationTitle(lesson.title)
                .navigationBarTitleDisplayMode(.inline)
            } else {
                ContentUnavailableView("Lesson not found", systemImage: "book.closed")
                    .navigationTitle(chapter.title)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private var chapterLessons: [MobileHandbookLesson] {
        MobileHandbookCatalog.lessons(for: chapter)
    }

    private func siblingBoxes(excluding lessonID: String) -> some View {
        VStack(spacing: FaloSpacing.small) {
            ForEach(chapterLessons.filter { $0.id != lessonID }) { other in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: FaloSpacing.large) {
                        ForEach(other.sections) { section in
                            sectionBlock(section, suppressHeading: other.title)
                        }
                    }
                    .padding(.top, FaloSpacing.small)
                    .padding(.bottom, FaloSpacing.xSmall)
                } label: {
                    HStack(alignment: .top, spacing: FaloSpacing.small) {
                        Image(systemName: symbol(for: other))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(BonsaiWorldColors.accent)
                            .frame(width: 18)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(other.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            if !other.summary.isEmpty {
                                Text(other.summary)
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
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
    }

    private func symbol(for lesson: MobileHandbookLesson) -> String {
        if chapter == .designGuidelines, let section = DesignGuidelineSection(rawValue: lesson.id) {
            return section.systemImage
        }
        return chapter.systemImage
    }

    private func sectionBlock(_ section: MobileHandbookSection, suppressHeading: String?) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            if section.heading != suppressHeading {
                Text(section.heading)
                    .font(FaloTypography.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            if chapter == .seasonalCare && section.id == "year" {
                MobileSeasonalRhythmDiagram()
            }
            ForEach(section.figures) { figure in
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
            ForEach(section.paragraphs, id: \.self) { paragraph in
                Text(paragraph)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            ForEach(section.bullets, id: \.self) { bullet in
                Text("· \(bullet)")
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            ForEach(section.callouts) { callout in
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(callout.title)
                        .font(FaloTypography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(callout.body)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                .padding(FaloSpacing.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BonsaiWorldColors.surface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
            }
        }
    }
}

private struct MobileSeasonalRhythmStage: Identifiable {
    let id: Int
    let title: String
    let symbol: String
    let note: String
}

private struct MobileSeasonalRhythmDiagram: View {
    private let columns = [GridItem(.adaptive(minimum: 132), spacing: FaloSpacing.small)]
    private let stages = [
        MobileSeasonalRhythmStage(id: 1, title: "Bud break", symbol: "circle.lefthalf.filled", note: "Notice first growth and compare it with the tree’s usual pattern."),
        MobileSeasonalRhythmStage(id: 2, title: "Active growth", symbol: "leaf.fill", note: "Growth and water use may rise; watch the tree and the weather."),
        MobileSeasonalRhythmStage(id: 3, title: "Growth slows", symbol: "leaf", note: "Look for maturing growth and the tree’s seasonal cues."),
        MobileSeasonalRhythmStage(id: 4, title: "Rest or reduced growth", symbol: "moon.zzz.fill", note: "Many temperate species rest; protection and watering still depend on species and conditions.")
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
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            Text("\(stage.id). \(stage.title)")
                                .font(FaloTypography.caption)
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

            Text("Illustrative temperate pattern, not a fixed calendar. Tropical and subtropical species, local climate and individual tree condition can follow a different rhythm.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
        .padding(.vertical, FaloSpacing.small)
    }
}
