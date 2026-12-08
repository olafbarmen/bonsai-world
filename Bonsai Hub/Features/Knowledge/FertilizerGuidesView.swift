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

    private var sidebarRows: [FertilizerGuideSidebarItem] {
        FertilizerGuides.stageIntents.map { .stage($0.stage) }
            + FertilizerGuideTopic.sidebarTopics.map { .topic($0) }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("Fertilizer Guides")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .padding(.horizontal, FaloSpacing.medium)
                .padding(.top, FaloSpacing.medium)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(sidebarRows) { item in
                        sidebarRow(item, showsDivider: item.id != sidebarRows.last?.id)
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.top, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.small)
            }
            .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.hero, style: .continuous))
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.bottom, FaloSpacing.medium)
        }
    }

    private func sidebarRow(_ item: FertilizerGuideSidebarItem, showsDivider: Bool) -> some View {
        let selected = selection == item
        let title: String
        let caption: String
        switch item {
        case .stage(let name):
            title = name
            caption = FertilizerGuides.stageIntents.first { $0.stage == name }?.action ?? ""
        case .topic(let topic):
            title = topic.title
            caption = topic.caption
        }
        return Button {
            selection = item
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: "leaf.circle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
                    .frame(width: 18, height: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(2)
                    if !caption.isEmpty {
                        Text(caption)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(FaloSpacing.small)
            .background(
                selected ? BonsaiWorldColors.accentSubtle : Color.clear,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(BonsaiWorldColors.border.opacity(0.55))
                        .frame(height: 1)
                        .padding(.leading, FaloSpacing.small)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(caption.isEmpty ? title : "\(title), \(caption)")
        .accessibilityAddTraits(selected ? .isSelected : [])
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
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                Text(stage)
                    .font(FaloTypography.greeting)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let intent {
                    Text(intent.action)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }

                if let card {
                    HandbookCollapseBox(title: stage, excerpt: card.lead ?? intent?.action ?? "", systemImage: "leaf.circle") {
                        inDepthBody(lead: card.lead, paragraphs: card.paragraphs, bullets: card.bullets)
                    }
                }

                if let columnIndex {
                    HandbookCollapseBox(title: "Fertilizing at a glance", systemImage: "leaf.circle") {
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
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(stage)
    }

    private func topicScroll(_ topic: FertilizerGuideTopic) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                Text(topic.title)
                    .font(FaloTypography.greeting)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(topic.caption)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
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
        HandbookCollapseBox(
            title: "Before you fertilize",
            excerpt: "What is this tree trying to become?",
            systemImage: "leaf.circle"
        ) {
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

            ForEach(FertilizerGuides.speciesRows) { row in
                HandbookCollapseBox(title: row.leading, systemImage: "leaf.circle") {
                    speciesGroupBody(leading: row.leading)
                }
            }

            HandbookCollapseBox(
                title: "Pine — special timing",
                excerpt: "Single-flush and double-flush pine",
                systemImage: "leaf.circle"
            ) {
                pineTimingBody
            }
        }
    }

    private func speciesGroupBody(leading: String) -> some View {
        let row = FertilizerGuides.speciesRows.first { $0.leading == leading }
        return VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            if let row {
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

    private var pineTimingBody: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            pineCard(title: "Single-flush pine", points: FertilizerGuides.pineSingleFlush)
            pineCard(title: "Double-flush pine", points: FertilizerGuides.pineDoubleFlush)
            Text(FertilizerGuides.pineWhy)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
        }
    }

    private func speciesGroupDetail(leading: String) -> some View {
        let row = FertilizerGuides.speciesRows.first { $0.leading == leading }
        return VStack(alignment: .leading, spacing: FaloSpacing.large) {
            Text(FertilizerGuides.startingPointsNote)
                .font(FaloTypography.caption)
                .foregroundStyle(.secondary)

            if let row {
                HandbookCollapseBox(title: row.leading, systemImage: "leaf.circle") {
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
        HandbookCollapseBox(title: "The bottom line", excerpt: FertilizerGuides.bottomLine, systemImage: "leaf.circle") {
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

            VStack(spacing: FaloSpacing.small) {
                HandbookCollapseBox(title: "When to start", systemImage: "leaf.circle") {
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

                HandbookCollapseBox(title: "When to reduce and stop", systemImage: "leaf.circle") {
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

            HandbookCollapseBox(title: "Sources and limits", excerpt: FertilizerGuides.sourceLimits, systemImage: "book.closed") {
                Text(FertilizerGuides.sourceLimits)
                    .font(FaloTypography.body)
                ForEach(FertilizerGuides.sources) { source in
                    if let url = URL(string: source.url) {
                        Link(source.title, destination: url)
                            .font(FaloTypography.body)
                    }
                }
            }
        }
    }

    // MARK: - Shared layout

    private func cardRow(_ cards: [FertilizerInDepthCard]) -> some View {
        VStack(spacing: FaloSpacing.small) {
            ForEach(cards) { card in
                inDepthCard(card)
            }
        }
    }

    private func cardGrid(_ cards: [FertilizerInDepthCard]) -> some View {
        VStack(spacing: FaloSpacing.small) {
            ForEach(cards) { card in
                inDepthCard(card)
            }
        }
    }

    private func inDepthCard(_ card: FertilizerInDepthCard) -> some View {
        HandbookCollapseBox(title: card.title, excerpt: card.lead ?? "", systemImage: "leaf.circle") {
            inDepthBody(lead: card.lead, paragraphs: card.paragraphs, bullets: card.bullets)
        }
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
            HandbookCollapseBox(title: title, excerpt: why ?? note ?? "", systemImage: "leaf.circle") {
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
        HandbookCollapseBox(title: title, systemImage: "leaf.circle") {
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
