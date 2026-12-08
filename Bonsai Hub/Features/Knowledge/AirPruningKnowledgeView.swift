//
//  AirPruningKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Air Pruning & Air Pots chapter body.
//

import SwiftUI

struct AirPruningKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: AirPruningKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.airPruning.systemImage,
            openingLine: AirPruningKnowledge.openingLine,
            disclaimer: AirPruningKnowledge.disclaimer,
            lessons: AirPruningKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = AirPruningKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .airPruning(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
