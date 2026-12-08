//
//  CareCalendarKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Care Calendar. Months follow the default Garden.
//

import SwiftUI

struct CareCalendarKnowledgeView: View {
    @Environment(UserProfileStore.self) private var profile
    @State private var selectedEntryID: String?

    private var garden: Garden? { profile.defaultGarden }

    private var entries: [CareCalendarEntry] {
        CareCalendarKnowledge.entries(
            hemisphere: garden?.hemisphere,
            season: garden?.season
        )
    }

    var body: some View {
        HandbookChapterReading(
            libraryTitle: "Knowledge",
            chapterTitle: CareCalendarKnowledge.pageTitle,
            systemImage: "calendar",
            openingLine: CareCalendarKnowledge.openingLine,
            disclaimer: CareCalendarKnowledge.disclaimer,
            lessons: readingLessons,
            pinsLeadImageAboveList: true,
            articleInCard: true,
            selectedLessonID: $selectedEntryID
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle(CareCalendarKnowledge.pageTitle)
        .onAppear { selectCurrentEntryIfNeeded() }
        .onChange(of: garden?.hemisphere) { _, _ in selectCurrentEntryIfNeeded(force: true) }
        .onChange(of: garden?.season) { _, _ in selectCurrentEntryIfNeeded(force: true) }
    }

    private var readingLessons: [HandbookReadingLesson] {
        entries.enumerated().map { index, entry in
            HandbookReadingLesson(
                id: entry.id,
                number: index + 1,
                title: entry.title,
                summary: entry.subtitle,
                blocks: entry.chapters.enumerated().map { chapterIndex, chapter in
                    var paragraphs: [String] = []
                    if chapterIndex == 0 {
                        paragraphs.append(contextLine)
                        if entry.continues {
                            paragraphs.append("This phase started earlier. It is still the reading for this month.")
                        }
                        if let seasonNote = CareCalendarKnowledge.seasonNote(
                            season: garden?.season,
                            chapters: entry.chapters
                        ) {
                            paragraphs.append(seasonNote)
                        }
                    }
                    if !chapter.summary.isEmpty {
                        paragraphs.append(chapter.summary)
                    }
                    if !chapter.note.isEmpty {
                        paragraphs.append(chapter.note)
                    }
                    return HandbookReadingBlock(
                        id: chapter.id,
                        heading: chapter.phase,
                        paragraphs: paragraphs,
                        bullets: [],
                        callouts: chapter.tasks.map {
                            HandbookReadingCallout(id: $0.id, title: $0.title, body: $0.line)
                        }
                    )
                }
            )
        }
    }

    private var contextLine: String {
        CareCalendarKnowledge.contextLine(
            gardenName: garden?.name,
            hemisphere: garden?.hemisphere,
            season: garden?.season
        )
    }

    private func selectCurrentEntryIfNeeded(force: Bool = false) {
        guard force || selectedEntryID == nil else { return }
        let month = Calendar.current.component(.month, from: .now)
        if let match = entries.first(where: { $0.id == "local-\(month)" }) {
            selectedEntryID = match.id
        } else {
            selectedEntryID = entries.first?.id
        }
    }
}

