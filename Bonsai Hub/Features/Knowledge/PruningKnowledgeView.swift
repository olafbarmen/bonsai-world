//
//  PruningKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Pruning chapter body.
//

import SwiftUI

struct PruningKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: PruningKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.pruning.systemImage,
            openingLine: PruningKnowledge.openingLine,
            disclaimer: PruningKnowledge.disclaimer,
            lessons: PruningKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = PruningKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .pruning(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}

#Preview {
    PruningKnowledgeView()
        .environment(AppState())
        .frame(width: 980, height: 860)
}
