//
//  PropagationKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Propagation chapter body.
//

import SwiftUI

struct PropagationKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: PropagationKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.propagation.systemImage,
            openingLine: PropagationKnowledge.openingLine,
            disclaimer: PropagationKnowledge.disclaimer,
            lessons: PropagationKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = PropagationKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .propagation(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
