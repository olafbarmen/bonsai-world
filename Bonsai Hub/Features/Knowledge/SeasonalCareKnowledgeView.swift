//
//  SeasonalCareKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Seasonal Care & Protection chapter body.
//

import SwiftUI

struct SeasonalCareKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: SeasonalCareKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.seasonalCare.systemImage,
            openingLine: SeasonalCareKnowledge.openingLine,
            disclaimer: SeasonalCareKnowledge.disclaimer,
            lessons: SeasonalCareKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = SeasonalCareKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .seasonalCare(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
