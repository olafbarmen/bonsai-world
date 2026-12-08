//
//  FormsStylesKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Bonsai Forms, Styles & Silhouette chapter body.
//

import SwiftUI

struct FormsStylesKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: FormsStylesKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.formsStyles.systemImage,
            openingLine: FormsStylesKnowledge.openingLine,
            disclaimer: FormsStylesKnowledge.disclaimer,
            lessons: FormsStylesKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = FormsStylesKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .formsStyles(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
