//
//  DisplayKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Display & Presentation chapter body.
//

import SwiftUI

struct DisplayKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: DisplayKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.display.systemImage,
            openingLine: DisplayKnowledge.openingLine,
            disclaimer: DisplayKnowledge.disclaimer,
            lessons: DisplayKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = DisplayKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .display(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
