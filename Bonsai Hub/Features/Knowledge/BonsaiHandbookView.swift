//
//  BonsaiHandbookView.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook — chapter list + chapter content.
//  Every chapter uses the same pattern: section/lesson list → detail.
//

import SwiftUI

struct BonsaiHandbookView: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var searchHits: [HandbookSearchHit] {
        HandbookSearch.hits(matching: trimmedSearch)
    }

    var body: some View {
        HSplitView {
            chapterColumn
                .frame(minWidth: 200, idealWidth: 240, maxWidth: 320)
            chapterDetail
                .frame(minWidth: 400)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Bonsai Handbook")
    }

    private var chapterColumn: some View {
        VStack(spacing: 0) {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                TextField("Search chapters", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(FaloTypography.body)
            }
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.vertical, FaloSpacing.small)
            .background(BonsaiWorldColors.surface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                    .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
            }
            .padding(.horizontal, FaloSpacing.medium)
            .padding(.top, FaloSpacing.medium)
            .padding(.bottom, FaloSpacing.small)

            if trimmedSearch.isEmpty {
                chapterNavigationList
            } else if searchHits.isEmpty {
                ContentUnavailableView(
                    "No handbook topics match that search.",
                    systemImage: "magnifyingglass"
                )
            } else {
                searchResultsList
            }
        }
        .faloScrollSurface()
    }

    private var chapterNavigationList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                Text("Chapters")
                    .font(FaloCardTypography.sectionTitle)
                    .tracking(FaloCardTypography.sectionTitleTracking)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .padding(.horizontal, FaloSpacing.medium)
                    .padding(.bottom, FaloSpacing.xSmall)

                ForEach(BonsaiHandbookChapter.allCases) { chapter in
                    chapterRow(chapter)
                }
            }
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func chapterRow(_ chapter: BonsaiHandbookChapter) -> some View {
        let selected = appState.selectedHandbookChapter == chapter
        return Button {
            appState.selectedHandbookChapter = chapter
        } label: {
            HStack(spacing: FaloSpacing.small) {
                Image(systemName: chapter.systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
                    .frame(width: 18)
                Text(chapter.title)
                    .font(.system(size: 13, weight: selected ? .semibold : .regular))
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, FaloSpacing.small)
            .padding(.vertical, FaloSpacing.small)
            .background(
                selected ? BonsaiWorldColors.accentSubtle : Color.clear,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, FaloSpacing.small)
        .accessibilityLabel(chapter.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var searchResultsList: some View {
        List(searchHits) { hit in
            Button {
                appState.openHandbookTopic(hit.topic)
                searchText = ""
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(hit.numberedTitle)
                        .font(FaloCardTypography.fieldValue)
                    Text(hit.chapterTitle)
                        .font(FaloTypography.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(.vertical, FaloSpacing.xSmall)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .faloWarmContentList()
    }

    @ViewBuilder
    private var chapterDetail: some View {
        switch appState.selectedHandbookChapter {
        case .designGuidelines:
            DesignGuidelinesChapterView()
        case .formsStyles:
            FormsStylesKnowledgeView()
        case .artistry:
            ArtistryKnowledgeView()
        case .material:
            MaterialKnowledgeView()
        case .pruning:
            PruningKnowledgeView()
        case .wiring:
            WiringKnowledgeView()
        case .repotting:
            RepottingKnowledgeView()
        case .watering:
            WateringKnowledgeView()
        case .potGuidelines:
            PotGuidelinesView()
        case .airPruning:
            AirPruningKnowledgeView()
        case .display:
            DisplayKnowledgeView()
        case .soilGuides:
            SoilKnowledgeView()
        case .fertilizing:
            FertilizingKnowledgeView()
        case .propagation:
            PropagationKnowledgeView()
        case .airLayering:
            AirLayeringKnowledgeView()
        case .tools:
            ToolsKnowledgeView()
        case .deadwood:
            DeadwoodKnowledgeView()
        case .advancedTechniques:
            AdvancedTechniquesKnowledgeView()
        case .collectionManagement:
            CollectionManagementKnowledgeView()
        case .treeHealth:
            TreeHealthKnowledgeView()
        case .seasonalCare:
            SeasonalCareKnowledgeView()
        }
    }
}

/// Design Guidelines — lesson list + the reading page from the handbook mockup.
private struct DesignGuidelinesChapterView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedItem: DesignGuidelinesListItem?

    private var resolvedItem: DesignGuidelinesListItem {
        selectedItem ?? .introduction
    }

    var body: some View {
        HSplitView {
            lessonColumn
                .frame(minWidth: 280, idealWidth: 340, maxWidth: 420)
            DesignGuidelinesArticle(item: resolvedItem)
                .frame(minWidth: 520)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            applyPendingOrDefaultSelection()
        }
        .onChange(of: appState.pendingHandbookTopic) { _, _ in
            applyPendingOrDefaultSelection()
        }
    }

    private var lessonColumn: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(DesignGuidelines.chapterTitle)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .padding(.horizontal, FaloSpacing.medium)
                .padding(.top, FaloSpacing.medium)

            ScrollView {
                LazyVStack(spacing: 2) {
                    lessonRow(
                        item: .introduction,
                        number: 1,
                        title: "Introduction",
                        excerpt: "Guidelines, not laws — a check, not a recipe."
                    )
                    ForEach(Array(DesignGuidelines.entries.enumerated()), id: \.element.section) { index, entry in
                        lessonRow(
                            item: .section(entry.section),
                            number: index + 2,
                            title: entry.section.title,
                            excerpt: entry.excerpt
                        )
                    }
                }
                .padding(.horizontal, FaloSpacing.small)
                .padding(.bottom, FaloSpacing.medium)
            }
        }
        .faloScrollSurface()
    }

    private func lessonRow(item: DesignGuidelinesListItem, number: Int, title: String, excerpt: String) -> some View {
        let selected = resolvedItem == item
        return Button {
            selectedItem = item
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: designGuidelineSymbol(item))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(selected ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)
                    .frame(width: 18, height: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(handbookNumberedTitle(number, title))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .lineLimit(2)
                    Text(excerpt)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(FaloSpacing.small)
            .background(
                selected ? BonsaiWorldColors.accentSubtle : Color.clear,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(handbookNumberedTitle(number, title))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func applyPendingOrDefaultSelection() {
        if applyPendingTopic() { return }
        if selectedItem == nil {
            selectedItem = .introduction
        }
    }

    private func applyPendingTopic() -> Bool {
        guard let topic = appState.pendingHandbookTopic else { return false }
        switch topic {
        case .designIntroduction:
            selectedItem = .introduction
        case .design(let section):
            selectedItem = .section(section)
        default:
            return false
        }
        appState.clearPendingHandbookTopic()
        return true
    }
}

private enum DesignGuidelinesListItem: Hashable {
    case introduction
    case section(DesignGuidelineSection)
}

private struct DesignGuidelinesArticle: View {
    let item: DesignGuidelinesListItem

    private var number: Int {
        switch item {
        case .introduction: 1
        case .section(let section): designGuidelineNumber(section)
        }
    }

    private var title: String {
        switch item {
        case .introduction: "Introduction"
        case .section(let section): section.title
        }
    }

    private var subtitle: String {
        switch item {
        case .introduction: "Guidelines, not laws — a check, not a recipe."
        case .section(let section): DesignGuidelines.entry(for: section).excerpt
        }
    }

    private var glanceLines: [String] {
        switch item {
        case .introduction:
            return [
                "These are guidelines, not laws.",
                "Use them as a check, not as a recipe.",
                "A young tree follows them more closely.",
                "An old tree may break them when the break is readable."
            ]
        case .section(let section):
            let entry = DesignGuidelines.entry(for: section)
            return [entry.excerpt, entry.onTheTree]
        }
    }

    private var otherEntries: [DesignGuidelineEntry] {
        switch item {
        case .introduction:
            DesignGuidelines.entries
        case .section(let section):
            DesignGuidelines.entries.filter { $0.section != section }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                header
                lead
                bodyCopy
                disclosures
                sourceLine
            }
            .padding(FaloSpacing.large)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .faloScrollSurface()
        .faloWorkspaceCanvas()
        .padding(FaloSpacing.medium)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: FaloSpacing.large) {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                HStack(spacing: FaloSpacing.xSmall) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 11, weight: .semibold))
                    Text("Bonsai Handbook")
                    Text("›")
                    Text(DesignGuidelines.chapterTitle)
                }
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

                Text(DesignGuidelines.chapterTitle.uppercased())
                    .font(FaloCardTypography.sectionTitle)
                    .tracking(FaloCardTypography.sectionTitleTracking)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)

                Text(handbookNumberedTitle(number, title))
                    .font(FaloTypography.greeting)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                Text(subtitle)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            glance
                .frame(width: 260)
        }
    }

    private var glance: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("Guideline at a glance")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            ForEach(glanceLines, id: \.self) { line in
                HStack(alignment: .top, spacing: FaloSpacing.xSmall) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .padding(.top, 2)
                    Text(line)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BonsaiWorldColors.accentSubtle, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
    }

    @ViewBuilder
    private var lead: some View {
        switch item {
        case .introduction:
            HStack(alignment: .top, spacing: FaloSpacing.medium) {
                Image("FaloBonsaiWash")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 168, height: 210)
                    .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                            .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                    }
                    .accessibilityLabel("Bonsai")
                if let opening = DesignGuidelines.introduction.first {
                    Text(opening)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        case .section(let section):
            let entry = DesignGuidelines.entry(for: section)
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                ForEach(Array(entry.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text("On the tree")
                        .font(FaloCardTypography.fieldLabel)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    Text(entry.onTheTree)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
            }
        }
    }

    @ViewBuilder
    private var bodyCopy: some View {
        if case .introduction = item {
            ForEach(Array(DesignGuidelines.introduction.dropFirst().dropLast().enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var disclosures: some View {
        VStack(spacing: FaloSpacing.small) {
            ForEach(otherEntries, id: \.section) { entry in
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: FaloSpacing.small) {
                        ForEach(Array(entry.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                            Text(paragraph)
                                .font(FaloTypography.body)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            Text("On the tree")
                                .font(FaloCardTypography.fieldLabel)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                            Text(entry.onTheTree)
                                .font(FaloTypography.body)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }
                    }
                    .padding(.top, FaloSpacing.small)
                    .padding(.bottom, FaloSpacing.xSmall)
                } label: {
                    HStack(alignment: .top, spacing: FaloSpacing.small) {
                        Image(systemName: designGuidelineSymbol(.section(entry.section)))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(BonsaiWorldColors.accent)
                            .frame(width: 18)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.section.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            Text(entry.excerpt)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(FaloSpacing.medium)
                .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                        .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
                }
            }
        }
    }

    @ViewBuilder
    private var sourceLine: some View {
        if case .introduction = item, let source = DesignGuidelines.introduction.last {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: "book.closed")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
                Text(source)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, FaloSpacing.small)
        }
    }
}

private func designGuidelineSymbol(_ item: DesignGuidelinesListItem) -> String {
    switch item {
    case .introduction:
        "book.closed"
        case .section(let section):
        section.systemImage
    }
}

func handbookNumberedTitle(_ number: Int, _ title: String) -> String {
    String(format: "%02d — %@", number, title)
}

private func designGuidelineNumber(_ section: DesignGuidelineSection) -> Int {
    (DesignGuidelineSection.allCases.firstIndex(of: section) ?? 0) + 2
}

#Preview {
    BonsaiHandbookView()
        .environment(AppState())
}
