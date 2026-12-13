//
//  BonsAIHelperButton.swift
//  Bonsai World
//
//  Small round BonsAI glyph beside page Help (?). Popover ask → short answer
//  in place (Apple Intelligence, then API key if needed). “Open in BonsAI for
//  more…” is optional for a longer thread.
//

import SwiftUI
import UniformTypeIdentifiers

enum BonsAIHelperGlyph {
    /// Same size family as ``HelpGlyph`` / questionmark.circle.
    static let systemName = "sparkles"
    static let font: Font = .system(size: 22, weight: .regular)
}

#if os(macOS)
struct BonsAIHelperButton: View {
    var pageTitle: String

    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Image(systemName: BonsAIHelperGlyph.systemName)
                .font(BonsAIHelperGlyph.font)
                .foregroundStyle(BonsaiWorldColors.accent)
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help("Ask BonsAI")
        .accessibilityLabel("Ask BonsAI")
        .accessibilityHint(pageTitle)
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            BonsAIHelperPopoverPanel(pageTitle: pageTitle) {
                isPresented = false
            }
        }
    }
}

/// Own view so Ask → answer updates reliably inside the popover.
private struct BonsAIHelperPopoverPanel: View {
    var pageTitle: String
    var onDismissForBonsAI: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(TreeService.self) private var treeService
    @Environment(PotService.self) private var potService
    @Environment(DisplayTableService.self) private var displayTableService
    @Environment(YamadoriService.self) private var yamadoriService
    @Environment(SeedBatchService.self) private var seedBatchService
    @Environment(NurseryPropagationService.self) private var nurseryPropagationService
    @Environment(TreeProjectService.self) private var treeProjectService
    @Environment(ReferenceDataService.self) private var referenceData
    @Environment(WorkService.self) private var workService
    @Environment(JournalService.self) private var journalService
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService

    @State private var draft = ""
    @State private var pendingJPEG: Data?
    @State private var answer = ""
    @State private var statusLine = ""
    @State private var isAsking = false
    @State private var engine: BonsAIConversationEngine?

    private var canAsk: Bool {
        guard !isAsking else { return false }
        if pendingJPEG != nil { return true }
        return !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text("Ask BonsAI")
                .font(FaloTypography.sectionHeading)
                .foregroundStyle(BonsaiWorldColors.textPrimary)

            Text("About \(pageTitle)")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            if let pendingJPEG {
                helperPendingPhoto(pendingJPEG)
            }

            TextField("Ask about this page…", text: $draft, axis: .vertical)
                .lineLimit(2...5)
                .textFieldStyle(.roundedBorder)
                .disabled(isAsking)
                .onSubmit { ask() }
                .onChange(of: draft) { _, newValue in
                    absorbImagePath(in: newValue)
                }
                .onPasteCommand(
                    of: [.image, .png, .jpeg, .heic, .tiff, .fileURL],
                    perform: { providers in
                        Task { await attachPastedImage(providers) }
                    }
                )

            HStack {
                Button("Ask") { ask() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canAsk)
                    .keyboardShortcut(.defaultAction)

                if isAsking {
                    ProgressView()
                        .controlSize(.small)
                }
                Spacer(minLength: 0)
            }

            Group {
                if isAsking {
                    Text("BonsAI is thinking…")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                } else if !answer.isEmpty {
                    ScrollView {
                        Text(answer)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                } else {
                    Text("Answer appears here after Ask.")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textTertiary)
                }
            }
            .frame(minHeight: 88, maxHeight: 200, alignment: .topLeading)

            if !statusLine.isEmpty {
                Text(statusLine)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textTertiary)
            }

            Button("Open in BonsAI for more…") {
                openInBonsAI()
            }
            .buttonStyle(.borderless)
            .foregroundStyle(BonsaiWorldColors.accent)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && answer.isEmpty)
        }
        .padding(FaloSpacing.large)
        .frame(minWidth: 320, idealWidth: 380, maxWidth: 420)
        .background(BonsaiWorldColors.canvas)
    }

    private func helperPendingPhoto(_ jpeg: Data) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            if let cgImage = BonsAIImageCodec.cgImage(from: jpeg) {
                Image(decorative: cgImage, scale: 1, orientation: .up)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 160, maxHeight: 120)
                    .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                    .accessibilityLabel("Photo")
            }
            Spacer(minLength: 0)
            Button {
                pendingJPEG = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove photo")
        }
    }

    private func absorbImagePath(in text: String) {
        let lines = text.components(separatedBy: .newlines)
        var kept: [String] = []
        var found: Data?
        for line in lines {
            if found == nil, let jpeg = BonsAIImageCodec.jpegThumbnailIfImagePath(line) {
                found = jpeg
            } else {
                kept.append(line)
            }
        }
        guard let found else { return }
        pendingJPEG = found
        let remainder = kept.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if remainder != text.trimmingCharacters(in: .whitespacesAndNewlines) {
            draft = remainder
        }
    }

    private func attachPastedImage(_ providers: [NSItemProvider]) async {
        guard let jpeg = await BonsAIImageCodec.jpegThumbnail(from: providers) else { return }
        pendingJPEG = jpeg
        absorbImagePath(in: draft)
    }

    private func ask() {
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let imageJPEG = pendingJPEG
        guard imageJPEG != nil || !question.isEmpty else { return }
        isAsking = true
        answer = ""
        statusLine = ""
        pendingJPEG = nil
        let tools = ContextToolsActionResolver.visibleActions(
            appState: appState,
            treeService: treeService,
            potService: potService,
            displayTableService: displayTableService,
            yamadoriService: yamadoriService,
            seedBatchService: seedBatchService,
            nurseryPropagationService: nurseryPropagationService,
            treeProjectService: treeProjectService
        )
        let titles = Self.flatEnabledContextToolTitles(tools)
        let promptBody = question.isEmpty ? "What do you see in this photo?" : question
        Task { @MainActor in
            defer { isAsking = false }
            await telldusService.refreshIfNeeded()
            await rainPointService.refreshIfNeeded()
            let prompt = BonsAIHelperUIGuidance.promptPrefix(pageTitle: pageTitle, contextToolTitles: titles)
                + sensorPromptSuffix()
                + "\n\n\(promptBody)"
            let session = BonsAIConversationEngine(context: helperContext())
            engine = session
            // 1) Free Apple Intelligence
            do {
                let reply = try await session.reply(
                    to: prompt,
                    imageJPEG: imageJPEG,
                    useCloudAPI: false
                )
                let text = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    answer = text
                    statusLine = "Free · Apple Intelligence"
                    return
                }
            } catch {
                statusLine = error.localizedDescription
            }

            // 2) Fall back to saved API key so the popover still answers in place
            let provider = BonsAIAPIConfiguration.provider
            if BonsAIAPIConfiguration.hasAPIKey(for: provider) {
                do {
                    let reply = try await session.reply(
                        to: prompt,
                        imageJPEG: imageJPEG,
                        useCloudAPI: true,
                        cloudProvider: provider
                    )
                    let text = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    answer = text.isEmpty ? "BonsAI returned an empty answer." : text
                    statusLine = "Used \(provider.title) API key"
                    return
                } catch {
                    answer = error.localizedDescription.isEmpty
                        ? "BonsAI could not answer. Check Apple Intelligence or API Add-on."
                        : error.localizedDescription
                    statusLine = ""
                    return
                }
            }

            if answer.isEmpty {
                answer = statusLine.isEmpty
                    ? "BonsAI could not answer on this Mac. Turn on Apple Intelligence, or add a key in API Add-on."
                    : statusLine
                statusLine = ""
            }
        }
    }

    private func openInBonsAI() {
        let question = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let seed = question.isEmpty ? answer : question
        BonsAIHelperSeed.store(seed)
        onDismissForBonsAI()
        appState.openBonsAI(
            treeID: appState.bonsaiContextTreeID
                ?? appState.treeWorkspaceTreeID
                ?? appState.selectedTreeID
        )
    }

    private func helperContext() -> BonsAIContext {
        let treeID = appState.bonsaiContextTreeID
            ?? appState.treeWorkspaceTreeID
            ?? appState.selectedTreeID
        guard let treeID, let tree = treeService.getTree(id: treeID) else {
            return BonsAIContext(tree: nil, gardenSensors: gardenSensorsBlock)
        }
        let healthCause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        let health = healthCause.isEmpty
            ? tree.healthStatus.title
            : "\(tree.healthStatus.title). \(healthCause)"
        let profile = BonsAIKnowledgeSupport.resolveProfile(
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID,
            botanicalName: tree.botanicalName
        )
        return BonsAIContext(tree: BonsAITreeContext(
            name: BonsAIContextText.displayName(
                nickname: tree.nickname,
                bonsaiName: tree.bonsaiName,
                botanicalName: tree.botanicalName
            ),
            species: BonsAIContextText.recorded(tree.botanicalName),
            age: BonsAIContextText.age(years: tree.ageInWholeYears()),
            size: BonsAIContextText.size(
                sizeClass: tree.sizeClassID.flatMap { referenceData.sizeClass(id: $0)?.name },
                heightMillimetres: tree.heightMillimetres,
                crownWidthMillimetres: tree.crownWidthMillimetres,
                nebariWidthMillimetres: tree.nebariWidthMillimetres,
                trunkDiameterMillimetres: tree.trunkDiameterMillimetres
            ),
            health: health,
            placement: BonsAIContextText.placement(
                strategy: tree.placementStrategy,
                season: tree.seasonPlacement
            ),
            location: BonsAIContextText.recorded(
                referenceData.location(id: tree.locationID)?.name ?? ""
            ),
            lastRepot: BonsAIContextText.lastRepot(date: tree.lastRepottedDate),
            history: helperHistory(for: tree),
            workLog: helperWorkLog(for: tree.id),
            speciesKnowledge: profile.map(BonsAIKnowledgeSupport.speciesDigest(for:)) ?? "",
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID
        ), gardenSensors: gardenSensorsBlock)
    }

    private var gardenSensorsBlock: String {
        BonsAIGardenSensorContext.promptBlock(
            telldus: telldusService,
            rainPoint: rainPointService,
            locationName: { referenceData.location(id: $0)?.name }
        )
    }

    private func sensorPromptSuffix() -> String {
        gardenSensorsBlock.isEmpty ? "" : "\n\n\(gardenSensorsBlock)"
    }

    private func helperHistory(for tree: Tree) -> String {
        var parts: [String] = []
        let known = tree.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
        if !known.isEmpty { parts.append(known) }
        let notes = tree.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty { parts.append(notes) }
        let journal = journalService.history(for: tree.id).prefix(5).map { entry in
            let date = entry.recordedAt.formatted(date: .abbreviated, time: .omitted)
            return "\(date): \(entry.text)"
        }
        parts.append(contentsOf: journal)
        return parts.joined(separator: "\n")
    }

    private func helperWorkLog(for treeID: UUID) -> String {
        workService.history(for: treeID).prefix(8).map { record in
            let name = workService.workType(id: record.workTypeID)?.name
                ?? CanonicalWorkTypeID.name(for: record.workTypeID)
            let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
            let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if notes.isEmpty { return "\(date) — \(name)" }
            return "\(date) — \(name): \(notes)"
        }
        .joined(separator: "\n")
    }

    private static func flatEnabledContextToolTitles(_ actions: [ActionDefinition]) -> [String] {
        var result: [String] = []
        for action in actions {
            guard action.kind == .action else { continue }
            if action.hasMenu {
                let childTitles = action.children
                    .filter { $0.kind == .action && $0.isEnabled }
                    .map(\.title)
                if action.isEnabled || !childTitles.isEmpty {
                    if childTitles.isEmpty {
                        result.append(action.title)
                    } else {
                        result.append("\(action.title) (\(childTitles.joined(separator: ", ")))")
                    }
                }
            } else if action.isEnabled {
                result.append(action.title)
            }
        }
        return result
    }
}
#endif
