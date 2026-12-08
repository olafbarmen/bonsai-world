//
//  FertilizingKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Fertilizing chapter body.
//  Practical recommendations stay in Knowledge → Fertilizer Guides.
//

import SwiftUI

struct FertilizingKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: FertilizingKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.fertilizing.systemImage,
            openingLine: FertilizingKnowledge.openingLine,
            disclaimer: FertilizingKnowledge.disclaimer,
            lessons: FertilizingKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = FertilizingKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .fertilizing(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}

#Preview {
    FertilizingKnowledgeView()
        .environment(AppState())
        .frame(width: 980, height: 860)
}
