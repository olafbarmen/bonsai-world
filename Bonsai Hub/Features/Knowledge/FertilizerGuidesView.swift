//
//  FertilizerGuidesView.swift
//  Bonsai World
//
//  Knowledge → Fertilizer Guides — Mac workspace: left stages + topics,
//  right pane shows the selected stage or topic.
//

import SwiftUI

/// Topics use the same titles as the previous single-page guide.
private enum FertilizerGuideTopic: String, Hashable, CaseIterable, Identifiable {
    case beforeYouFertilize
    case glance
    case whenToFeed
    case speciesGuide
    case choosing
    case bottomLine
    case inDepth

    var id: Self { self }

    var title: String {
        switch self {
        case .beforeYouFertilize: "Before you fertilize"
        case .glance: "Fertilizing at a glance"
        case .whenToFeed: "When does feeding start?"
        case .speciesGuide: "Species guide"
        case .choosing: "Choosing a fertilizer"
        case .bottomLine: "The bottom line"
        case .inDepth: FertilizerGuides.inDepthTitle
        }
    }

    var caption: String {
        switch self {
        case .beforeYouFertilize: "What is this tree trying to become?"
        case .glance: "Development, recovery, and refinement at a glance"
        case .whenToFeed: "Tree signal → action"
        case .speciesGuide: "Starting points by species group"
        case .choosing: "Choose by function, not by brand"
        case .bottomLine: "Growth, patience, or control"
        case .inDepth: FertilizerGuides.inDepthLead
        }
    }

    /// Sidebar topics below the stage intents.
    static var sidebarTopics: [FertilizerGuideTopic] {
        allCases.filter { $0 != .beforeYouFertilize }
    }
}

private enum FertilizerGuideSidebarItem: Hashable, Identifiable {
    case stage(String)
    case topic(FertilizerGuideTopic)

    var id: String {
        switch self {
        case .stage(let name): "stage-\(name)"
        case .topic(let topic): "topic-\(topic.rawValue)"
        }
    }
}

private enum FertilizerSpeciesTopic: Hashable, Identifiable {
    case group(String)
    case pineSpecialTiming

    var id: String {
        switch self {
        case .group(let leading): leading
        case .pineSpecialTiming: "pine-special-timing"
        }
    }

    var title: String {
        switch self {
        case .group(let leading): leading
        case .pineSpecialTiming: "Pine — special timing"
        }
    }
}

struct FertilizerGuidesView: View {
    @State private var selection: FertilizerGuideSidebarItem? =
        FertilizerGuides.stageIntents.first.map { .stage($0.stage) }
    @State private var speciesPath = NavigationPath()

    var body: some View {
        HSplitView {
            sidebar
                .faloScrollSurface()
                .frame(minWidth: 220, idealWidth: 280, maxWidth: 340)

            detailPane
                .frame(minWidth: 400)
        }
        .onChange(of: selection) { _, _ in
            speciesPath = NavigationPath()
        }
        .faloScrollSurface()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Fertilizer Guides")
    }

    private var sidebar: some View {
        List(selection: $selection) {
            Section {
                ForEach(FertilizerGuides.stageIntents, id: \.stage) { intent in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(intent.stage)
                            .font(FaloCardTypography.fieldValue)
                        Text(intent.action)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    .tag(FertilizerGuideSidebarItem.stage(intent.stage))
                    .accessibilityLabel("\(intent.stage), \(intent.action)")
                }
            } header: {
                Text("Before you fertilize")
            }

            Section {
                ForEach(FertilizerGuideTopic.sidebarTopics) { topic in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(topic.title)
                            .font(FaloCardTypography.fieldValue)
                        Text(topic.caption)
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    .tag(FertilizerGuideSidebarItem.topic(topic))
                }
            }
        }
    }

    private var detailPane: some View {
        NavigationStack(path: $speciesPath) {
            Group {
                if let selection {
                    switch selection {
                    case .stage(let name):
                        stageScroll(name)
                    case .topic(let topic):
                        topicScroll(topic)
                    }
                } else {
                    ContentUnavailableView(
                        FertilizerGuides.chapterTitle,
                        systemImage: "leaf.circle",
                        description: Text(FertilizerGuides.openingLine)
                    )
                }
            }
            .navigationDestination(for: FertilizerSpeciesTopic.self) { topic in
                speciesDestination(topic)
            }
        }
    }

    private func stageScroll(_ stage: String) -> some View {
        let intent = FertilizerGuides.stageIntents.first { $0.stage == stage }
        let card = FertilizerGuides.inDepthStages.first { $0.title == stage }
        let columnIndex = FertilizerGuides.glanceColumnHeaders.firstIndex(of: stage)

        return ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.xxLarge) {
                DetailCard(title: stage) {
                    if let intent {
                        Text(intent.action)
                            .font(FaloCardTypography.fieldLabel)
                            .foregroundStyle(.secondary)
                            .padding(.bottom, FaloSpacing.xSmall)
                    }
                    if let card {
                        inDepthBody(lead: card.lead, paragraphs: card.paragraphs, bullets: card.bullets)
                    }
                }

                if let columnIndex {
                    DetailCard(title: "Fertilizing at a glance") {
                        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                            ForEach(FertilizerGuides.glanceRows) { row in
                                if row.cells.indices.contains(columnIndex) {
                                    HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.medium) {
                                        Text(row.leading)
                                            .font(FaloCardTypography.fieldLabel)
                                            .foregroundStyle(.secondary)
                                            .frame(width: 168, alignment: .leading)
                                        Text(row.cells[columnIndex])
                                            .font(FaloCardTypography.fieldValue)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .accessibilityElement(children: .combine)
                                    .accessibilityLabel("\(row.leading), \(row.cells[columnIndex])")
                                }
                            }
                        }
                    }
                }

                Text(FertilizerGuides.lookAtTheTree)
                    .font(FaloTypography.body)
                    .foregroundStyle(.secondary)
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(stage)
    }

    private func topicScroll(_ topic: FertilizerGuideTopic) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.xxLarge) {
                switch topic {
                case .beforeYouFertilize:
                    beforeYouFertilize
                case .glance:
                    glance
                case .whenToFeed:
                    whenToFeed
                case .speciesGuide:
                    speciesGuideHub
                case .choosing:
                    choosingFertilizer
                case .bottomLine:
                    bottomLine
                case .inDepth:
                    inDepth
                }
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(topic.title)
    }

    @ViewBuilder
    private func speciesDestination(_ topic: FertilizerSpeciesTopic) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.xxLarge) {
                switch topic {
                case .group(let leading):
                    speciesGroupDetail(leading: leading)
                case .pineSpecialTiming:
                    pineTiming
                }
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(topic.title)
    }

    // MARK: - Topics (existing titles and copy)

    private var beforeYouFertilize: some View {
        DetailCard(title: "Before you fertilize") {
            Text("What is this tree trying to become?")
                .font(FaloCardTypography.fieldLabel)
                .foregroundStyle(.secondary)
                .padding(.bottom, FaloSpacing.xSmall)

            ForEach(FertilizerGuides.stageIntents, id: \.stage) { intent in
                HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.medium) {
                    Text(intent.stage)
                        .font(FaloCardTypography.fieldLabel)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: FaloSpacing.small)
                    Text(intent.action)
                        .font(FaloCardTypography.fieldValue)
                        .multilineTextAlignment(.trailing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(intent.stage), \(intent.action)")
            }

            Text(FertilizerGuides.lookAtTheTree)
                .font(FaloTypography.body)
                .padding(.top, FaloSpacing.small)
        }
    }

    private var glance: some View {
        guideSection(
            title: "Fertilizing at a glance",
            note: FertilizerGuides.rhythmNote,
            why: FertilizerGuides.glanceWhy
        ) {
            KnowledgeGuideMatrix(
                leadingHeader: "",
                columnHeaders: FertilizerGuides.glanceColumnHeaders,
                rows: FertilizerGuides.glanceRows,
                leadingColumnWidth: 168
            )
        }
    }

    private var whenToFeed: some View {
        guideSection(
            title: "When does feeding start?",
            note: nil,
            why: FertilizerGuides.whenToFeedWhy
        ) {
            KnowledgeGuideMatrix(
                leadingHeader: "Tree signal",
                columnHeaders: ["Action"],
                rows: FertilizerGuides.whenToFeedRows,
                leadingColumnWidth: 220
            )
        }
    }

    private var speciesGuideHub: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.large) {
            Text(FertilizerGuides.startingPointsNote)
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)

            DetailCard(title: "Species guide") {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(FertilizerGuides.speciesRows) { row in
                        NavigationLink(value: FertilizerSpeciesTopic.group(row.leading)) {
                            HStack {
                                Text(row.leading)
                                    .font(FaloTypography.body)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, FaloSpacing.small)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if row.leading != FertilizerGuides.speciesRows.last?.leading {
                            Divider()
                        }
                    }
                }
            }

            NavigationLink(value: FertilizerSpeciesTopic.pineSpecialTiming) {
                HStack {
                    VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                        Text("Pine — special timing")
                            .font(FaloTypography.body)
                        Text("Single-flush and double-flush pine")
                            .font(FaloTypography.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, FaloSpacing.xSmall)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func speciesGroupDetail(leading: String) -> some View {
        let row = FertilizerGuides.speciesRows.first { $0.leading == leading }
        return VStack(alignment: .leading, spacing: FaloSpacing.large) {
            Text(FertilizerGuides.startingPointsNote)
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)

            if let row {
                DetailCard(title: row.leading) {
                    VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                        ForEach(Array(FertilizerGuides.speciesColumnHeaders.enumerated()), id: \.offset) { index, header in
                            if row.cells.indices.contains(index) {
                                HStack(alignment: .firstTextBaseline, spacing: FaloSpacing.medium) {
                                    Text(header)
                                        .font(FaloCardTypography.fieldLabel)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 120, alignment: .leading)
                                    Text(row.cells[index])
                                        .font(FaloCardTypography.fieldValue)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityLabel("\(header), \(row.cells[index])")
                            }
                        }
                    }
                }
            }

            if leading.hasPrefix("Pine") {
                NavigationLink(value: FertilizerSpeciesTopic.pineSpecialTiming) {
                    Text("Pine — special timing")
                        .font(FaloTypography.body)
                }
            }
        }
    }

    private var pineTiming: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("Pine — special timing")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)

            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                pineCard(title: "Single-flush pine", points: FertilizerGuides.pineSingleFlush)
                pineCard(title: "Double-flush pine", points: FertilizerGuides.pineDoubleFlush)
            }

            Text(FertilizerGuides.pineWhy)
                .font(FaloTypography.body)
                .foregroundStyle(.secondary)
        }
    }

    private var choosingFertilizer: some View {
        guideSection(
            title: "Choosing a fertilizer",
            note: nil,
            why: FertilizerGuides.choosingWhy
        ) {
            KnowledgeGuideMatrix(
                leadingHeader: "What you want",
                columnHeaders: ["Useful approach"],
                rows: FertilizerGuides.choosingRows,
                leadingColumnWidth: 240
            )
        }
    }

    private var bottomLine: some View {
        DetailCard(title: "The bottom line") {
            Text(FertilizerGuides.bottomLine)
                .font(FaloTypography.body)
        }
    }

    private var inDepth: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.xxLarge + FaloSpacing.large) {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                Text(FertilizerGuides.inDepthTitle)
                    .font(FaloTypography.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(FertilizerGuides.inDepthLead)
                    .font(FaloTypography.body)
                    .foregroundStyle(.secondary)
            }

            cardRow(FertilizerGuides.inDepthStages)

            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                DetailCard(title: "When to start") {
                    Text(FertilizerGuides.inDepthStartParagraphs[0])
                        .font(FaloTypography.body)
                    VStack(alignment: .leading, spacing: FaloSpacing.small) {
                        ForEach(FertilizerGuides.inDepthStartSigns, id: \.self) { item in
                            Text("· \(item)")
                                .font(FaloTypography.body)
                        }
                    }
                    .padding(.vertical, FaloSpacing.xSmall)
                    Text(FertilizerGuides.inDepthStartParagraphs[1])
                        .font(FaloTypography.body)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)

                DetailCard(title: "When to reduce and stop") {
                    inDepthBody(paragraphs: FertilizerGuides.inDepthStopParagraphs)
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }

            Text("Fertilizer types")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)
            cardGrid(FertilizerGuides.inDepthTypes)

            Text("The tree changes the answer")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)
            cardGrid(FertilizerGuides.inDepthSpecies)

            Text("A simple decision")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)
            cardRow(FertilizerGuides.inDepthDecision)
            Text(FertilizerGuides.inDepthDecisionClose)
                .font(FaloTypography.body)
                .foregroundStyle(.secondary)

            Text("Common mistakes")
                .font(FaloTypography.headline)
                .accessibilityAddTraits(.isHeader)
            cardGrid(FertilizerGuides.inDepthMistakes)
        }
    }

    // MARK: - Shared layout

    private func cardRow(_ cards: [FertilizerInDepthCard]) -> some View {
        HStack(alignment: .top, spacing: FaloSpacing.medium) {
            ForEach(cards) { card in
                inDepthCard(card)
            }
        }
    }

    private func cardGrid(_ cards: [FertilizerInDepthCard]) -> some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: FaloSpacing.medium),
                GridItem(.flexible(), spacing: FaloSpacing.medium)
            ],
            alignment: .leading,
            spacing: FaloSpacing.medium
        ) {
            ForEach(cards) { card in
                inDepthCard(card)
            }
        }
    }

    private func inDepthCard(_ card: FertilizerInDepthCard) -> some View {
        DetailCard(title: card.title) {
            inDepthBody(lead: card.lead, paragraphs: card.paragraphs, bullets: card.bullets)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func inDepthBody(
        lead: String? = nil,
        paragraphs: [String] = [],
        bullets: [String] = []
    ) -> some View {
        if let lead {
            Text(lead)
                .font(FaloCardTypography.fieldValue)
                .padding(.bottom, FaloSpacing.xSmall)
        }
        ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
            Text(paragraph)
                .font(FaloTypography.body)
        }
        if !bullets.isEmpty {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                ForEach(Array(bullets.enumerated()), id: \.offset) { _, item in
                    Text("· \(item)")
                        .font(FaloTypography.body)
                }
            }
            .padding(.top, paragraphs.isEmpty && lead == nil ? 0 : FaloSpacing.xSmall)
        }
    }

    private func guideSection<Content: View>(
        title: String,
        note: String?,
        why: String?,
        @ViewBuilder matrix: @escaping () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            DetailCard(title: title) {
                matrix()
            }

            if let note {
                Text(note)
                    .font(FaloTypography.caption)
                    .foregroundStyle(.secondary)
            }

            if let why {
                Text(why)
                    .font(FaloTypography.body)
            }
        }
    }

    private func pineCard(title: String, points: [String]) -> some View {
        DetailCard(title: title) {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                    Text("· \(point)")
                        .font(FaloTypography.body)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

#Preview {
    FertilizerGuidesView()
        .frame(width: 980, height: 860)
}
