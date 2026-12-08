//
//  SoilKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Soil & Substrate chapter body.
//

import SwiftUI

struct SoilKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: SoilKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.soilGuides.systemImage,
            openingLine: SoilKnowledge.openingLine,
            disclaimer: SoilKnowledge.disclaimer,
            lessons: SoilKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = SoilKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .soil(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
