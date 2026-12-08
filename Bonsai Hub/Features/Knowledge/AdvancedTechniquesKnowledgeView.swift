//
//  AdvancedTechniquesKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Advanced Techniques chapter body.
//

import SwiftUI

struct AdvancedTechniquesKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: AdvancedTechniquesKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.advancedTechniques.systemImage,
            openingLine: AdvancedTechniquesKnowledge.openingLine,
            disclaimer: AdvancedTechniquesKnowledge.disclaimer,
            lessons: AdvancedTechniquesKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = AdvancedTechniquesKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .advancedTechniques(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
