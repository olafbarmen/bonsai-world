//
//  PotGuidelinesView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Pots & Containers chapter body.
//

import SwiftUI

struct PotGuidelinesView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedLessonID: String?

    var body: some View {
        HandbookChapterReading(
            chapterTitle: PotGuidelines.chapterTitle,
            systemImage: BonsaiHandbookChapter.potGuidelines.systemImage,
            openingLine: PotGuidelines.openingLine,
            disclaimer: PotGuidelines.disclaimer,
            lessons: PotGuidelines.lessons.map(\.handbookReading),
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
            selectedLessonID = PotGuidelines.lessons.first?.id
        }
    }

    private func applyPending() -> Bool {
        guard case .pot(let id) = appState.pendingHandbookTopic else { return false }
        selectedLessonID = id
        appState.clearPendingHandbookTopic()
        return true
    }
}

#Preview {
    PotGuidelinesView()
        .environment(AppState())
}
