//
//  WiringKnowledgeView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Wiring chapter body.
//

import SwiftUI

struct WiringKnowledgeView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: WiringKnowledge.chapterTitle,
            systemImage: BonsaiHandbookChapter.wiring.systemImage,
            openingLine: WiringKnowledge.openingLine,
            disclaimer: WiringKnowledge.disclaimer,
            lessons: WiringKnowledge.lessons.map(\.handbookReading),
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
            selectedLessonID = WiringKnowledge.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .wiring(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}

#Preview {
    WiringKnowledgeView()
        .environment(AppState())
        .frame(width: 980, height: 860)
}
