//
//  DeadwoodKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Deadwood chapter body.
//

import SwiftUI

struct DeadwoodKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: DeadwoodKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.deadwood.systemImage,
            openingLine: DeadwoodKnowledge.openingLine,
            disclaimer: DeadwoodKnowledge.disclaimer,
            lessons: DeadwoodKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = DeadwoodKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .deadwood(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
