//
//  ArtistryKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Bonsai Artistry & the Bonsai Eye chapter body.
//

import SwiftUI

struct ArtistryKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: ArtistryKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.artistry.systemImage,
            openingLine: ArtistryKnowledge.openingLine,
            disclaimer: ArtistryKnowledge.disclaimer,
            lessons: ArtistryKnowledge.lessons.map(\.handbookReading),
            selectedLessonID: $selectedLessonID
        )
        .onAppear { applyPendingOrDefault() }
        .onChange(of: appState.pendingHandbookTopic) { _, _ in
            applyPendingOrDefault()
        }
    }

    private func applyPendingOrDefault() {
        if applyPending() { return }
        if selectedLessonID == nil {
            selectedLessonID = ArtistryKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .artistry(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
