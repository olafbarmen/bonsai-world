//
//  AirLayeringKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Air Layering chapter body.
//

import SwiftUI

struct AirLayeringKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: AirLayeringKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.airLayering.systemImage,
            openingLine: AirLayeringKnowledge.openingLine,
            disclaimer: AirLayeringKnowledge.disclaimer,
            lessons: AirLayeringKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = AirLayeringKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .airLayering(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
