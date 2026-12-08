//
//  WateringKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Watering chapter body.
//

import SwiftUI

struct WateringKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: WateringKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.watering.systemImage,
            openingLine: WateringKnowledge.openingLine,
            disclaimer: WateringKnowledge.disclaimer,
            lessons: WateringKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = WateringKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .watering(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}

#Preview {
    WateringKnowledgeView()
        .environment(AppState())
        .frame(width: 980, height: 860)
}
