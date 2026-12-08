//
//  MaterialKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Bonsai Material & Sourcing chapter body.
//

import SwiftUI

struct MaterialKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: MaterialKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.material.systemImage,
            openingLine: MaterialKnowledge.openingLine,
            disclaimer: MaterialKnowledge.disclaimer,
            lessons: MaterialKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = MaterialKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .material(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
