//
//  TreeHealthKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Tree Health chapter body.
//

import SwiftUI

struct TreeHealthKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: TreeHealthKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.treeHealth.systemImage,
            openingLine: TreeHealthKnowledge.openingLine,
            disclaimer: TreeHealthKnowledge.disclaimer,
            lessons: TreeHealthKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = TreeHealthKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .treeHealth(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
