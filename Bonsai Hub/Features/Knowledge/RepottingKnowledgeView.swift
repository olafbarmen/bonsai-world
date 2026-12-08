//
//  RepottingKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Repotting chapter body.
//  Practical fertilizing after root work stays in Fertilizer Guides.
//

import SwiftUI

struct RepottingKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: RepottingKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.repotting.systemImage,
            openingLine: RepottingKnowledge.openingLine,
            disclaimer: RepottingKnowledge.disclaimer,
            lessons: RepottingKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = RepottingKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .repotting(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}

#Preview {
    RepottingKnowledgeView()
        .environment(AppState())
        .frame(width: 980, height: 860)
}
