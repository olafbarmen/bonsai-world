//
//  ToolsKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Tools & Equipment chapter body.
//

import SwiftUI

struct ToolsKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: ToolsKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.tools.systemImage,
            openingLine: ToolsKnowledge.openingLine,
            disclaimer: ToolsKnowledge.disclaimer,
            lessons: ToolsKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = ToolsKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .tools(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
