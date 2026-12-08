//
//  CollectionManagementKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Bonsai Collection Management chapter body.
//

import SwiftUI

struct CollectionManagementKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: CollectionManagementKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.collectionManagement.systemImage,
            openingLine: CollectionManagementKnowledge.openingLine,
            disclaimer: CollectionManagementKnowledge.disclaimer,
            lessons: CollectionManagementKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = CollectionManagementKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .collectionManagement(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}
