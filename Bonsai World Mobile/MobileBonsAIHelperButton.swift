//
//  MobileBonsAIHelperButton.swift
//  Bonsai World
//
//  Floating sparkles control (not menu bar). Sheet asks in place via API key;
//  optional Open in BonsAI for more. Same dual-mode as Mac: app how-to + grower advice.
//

import PhotosUI
import SwiftUI
import UIKit

struct MobileBonsAIHelperButton: View {
    var pageTitle: String
    var treeID: UUID? = nil

    @Environment(DemoLibrary.self) private var library
    @Environment(TelldusService.self) private var telldusService
    @Environment(RainPointService.self) private var rainPointService
    @Environment(\.appendMobileRoute) private var appendMobileRoute
    @State private var isPresented = false
    /// Class session so sheet remounts cannot wipe Ask mid-typing.
    @State private var compose = BonsAIComposeSession()
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var answer = ""
    @State private var statusLine = ""
    @State private var isAsking = false
    @State private var engine: BonsAIConversationEngine?

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Image(systemName: BonsAIHelperGlyph.systemName)
                .font(MobileHelpGlyph.font)
                .foregroundStyle(BonsaiWorldColors.accent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .background(
                    Circle()
                        .fill(BonsaiWorldColors.surface)
                        .shadow(color: .black.opacity(0.12), radius: 4, y: 1)
                )
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Ask BonsAI")
        .accessibilityHint(pageTitle)
        .sheet(isPresented: $isPresented) {
            helperSheet
        }
    }

    private var canAsk: Bool {
        guard !isAsking else { return false }
        if compose.pendingJPEG != nil { return true }
        return !compose.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var helperSheet: some View {
        @Bindable var compose = compose
        return NavigationStack {
                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    Text("About \(pageTitle)")
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)

                    if let pendingJPEG = compose.pendingJPEG {
                        helperPendingPhoto(pendingJPEG)
                    }

                    HStack(spacing: FaloSpacing.small) {
                        PhotosPicker(selection: $photoPickerItem, matching: .images, photoLibrary: .shared()) {
                            Image(systemName: "photo")
                                .font(.body.weight(.medium))
                                .foregroundStyle(BonsaiWorldColors.accent)
                                .frame(width: 36, height: 36)
                                .contentShape(Rectangle())
                        }
                        .disabled(isAsking)
                        .accessibilityLabel("Add photo")
                        .onChange(of: photoPickerItem) { _, item in
                            Task { await attachPickedPhoto(item) }
                        }

                        Button {
                            attachClipboardImageIfAvailable()
                        } label: {
                            Image(systemName: "doc.on.clipboard")
                                .font(.body.weight(.medium))
                                .foregroundStyle(BonsaiWorldColors.accent)
                                .frame(width: 36, height: 36)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isAsking || !UIPasteboard.general.hasImages)
                        .accessibilityLabel("Paste photo")

                        MobileAskTextField(
                            text: $compose.draft,
                            placeholder: "Ask about this page…",
                            isEnabled: !isAsking,
                            onSubmit: ask,
                            onPasteImage: { data in
                                if let jpeg = BonsAIImageCodec.jpegThumbnail(from: data) {
                                    compose.pendingJPEG = jpeg
                                }
                            }
                        )
                        .id("bonsai-helper-ask-field")
                        .frame(height: 36)
                        .padding(.horizontal, FaloSpacing.small)
                        .background(
                            BonsaiWorldColors.surface,
                            in: RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: FaloRadius.small, style: .continuous)
                                .strokeBorder(BonsaiWorldColors.textTertiary.opacity(0.35), lineWidth: 1)
                        )
                    }

                    Button {
                        ask()
                    } label: {
                        HStack {
                            Text("Ask")
                            if isAsking { ProgressView().controlSize(.small) }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canAsk)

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
                            }
                        } else {
                            Text("Answer appears here after Ask.")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textTertiary)
                        }
                    }
                    .frame(minHeight: 100, alignment: .topLeading)

                    if !statusLine.isEmpty {
                        Text(statusLine)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textTertiary)
                    }

                    Button("Open in BonsAI for more…") {
                        BonsAIHelperSeed.store(
                            compose.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? answer
                                : compose.draft
                        )
                        isPresented = false
                        appendMobileRoute(.bonsai(treeID))
                    }
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .disabled(
                        compose.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            && answer.isEmpty
                    )

                    Spacer(minLength: 0)
                }
                .padding(FaloSpacing.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(BonsaiWorldColors.canvas)
                .navigationTitle("Ask BonsAI")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { isPresented = false }
                    }
                }
                .toolbarBackground(BonsaiWorldColors.canvas, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .onAppear { library.beginFormEditing() }
                .onDisappear { library.endFormEditing() }
        }
        .presentationDetents([.medium, .large])
        .tint(BonsaiWorldColors.accent)
        .preferredColorScheme(.light)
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
                compose.pendingJPEG = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove photo")
        }
    }

    private func attachPickedPhoto(_ item: PhotosPickerItem?) async {
        photoPickerItem = nil
        guard let item else { return }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let jpeg = BonsAIImageCodec.jpegThumbnail(from: data)
        else { return }
        compose.pendingJPEG = jpeg
    }

    private func attachClipboardImageIfAvailable() {
        guard let image = UIPasteboard.general.image,
              let data = image.jpegData(compressionQuality: 0.92) ?? image.pngData(),
              let jpeg = BonsAIImageCodec.jpegThumbnail(from: data)
        else { return }
        compose.pendingJPEG = jpeg
    }

    private func ask() {
        let question = compose.draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let imageJPEG = compose.pendingJPEG
        guard imageJPEG != nil || !question.isEmpty else { return }
        isAsking = true
        answer = ""
        statusLine = ""
        compose.clearAfterAsk()
        let promptBody = question.isEmpty ? "What do you see in this photo?" : question
        Task { @MainActor in
            defer { isAsking = false }
            await telldusService.refreshIfNeeded()
            await rainPointService.refreshIfNeeded()
            let prompt = BonsAIHelperUIGuidance.promptPrefixMobile(pageTitle: pageTitle)
                + sensorPromptSuffix()
                + "\n\n\(promptBody)"
            let session = BonsAIConversationEngine(context: helperContext())
            engine = session
            let provider = BonsAIAPIConfiguration.provider
            guard BonsAIAPIConfiguration.hasAPIKey(for: provider)
                    || BonsAIAPIConfiguration.hasAPIKey(for: .anthropic)
                    || BonsAIAPIConfiguration.hasAPIKey(for: .openAI)
            else {
                answer = "Add a Claude or OpenAI key in API Add-on to ask here on iPhone."
                return
            }
            let useProvider: BonsAIAPIProvider = {
                if BonsAIAPIConfiguration.hasAPIKey(for: provider) { return provider }
                if BonsAIAPIConfiguration.hasAPIKey(for: .anthropic) { return .anthropic }
                return .openAI
            }()
            do {
                let reply = try await session.reply(
                    to: prompt,
                    imageJPEG: imageJPEG,
                    useCloudAPI: true,
                    cloudProvider: useProvider
                )
                let text = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
                answer = text.isEmpty ? "BonsAI returned an empty answer." : text
                statusLine = "Used \(useProvider.title) API key"
            } catch {
                answer = error.localizedDescription.isEmpty
                    ? "BonsAI could not answer. Check API Add-on."
                    : error.localizedDescription
            }
        }
    }

    private func helperContext() -> BonsAIContext {
        guard let treeID, let tree = library.tree(id: treeID) else {
            return BonsAIContext(tree: nil, gardenSensors: gardenSensorsBlock)
        }
        let healthCause = tree.healthCause.trimmingCharacters(in: .whitespacesAndNewlines)
        let health = healthCause.isEmpty
            ? tree.healthStatus.title
            : "\(tree.healthStatus.title). \(healthCause)"
        let known = tree.knownHistory.trimmingCharacters(in: .whitespacesAndNewlines)
        let notes = tree.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let history = [known, notes].filter { !$0.isEmpty }.joined(separator: "\n")
        let profile = BonsAIKnowledgeSupport.resolveProfile(
            speciesID: tree.speciesID,
            cultivarID: tree.cultivarID,
            botanicalName: tree.botanicalName
        )
        return BonsAIContext(tree: BonsAITreeContext(
            name: MobileTreePresentation.title(for: tree),
            species: BonsAIContextText.recorded(tree.botanicalName),
            age: BonsAIContextText.age(years: tree.ageInWholeYears()),
            size: BonsAIContextText.size(
                sizeClass: tree.sizeClassID.flatMap { id in
                    library.orderedSizeClasses.first { $0.id == id }?.name
                },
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
            location: BonsAIContextText.recorded(library.locationName(for: tree.locationID) ?? ""),
            lastRepot: BonsAIContextText.lastRepot(date: tree.lastRepottedDate),
            history: history,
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
            locationName: { library.locationName(for: $0) }
        )
    }

    private func sensorPromptSuffix() -> String {
        gardenSensorsBlock.isEmpty ? "" : "\n\n\(gardenSensorsBlock)"
    }

    private func helperWorkLog(for treeID: UUID) -> String {
        library.work(for: treeID).prefix(8).map { record in
            let name = library.orderedWorkTypes.first { $0.id == record.workTypeID }?.name
                ?? CanonicalWorkTypeID.name(for: record.workTypeID)
            let date = record.performedAt.formatted(date: .abbreviated, time: .omitted)
            let notes = record.notes.trimmingCharacters(in: .whitespacesAndNewlines)
            if notes.isEmpty { return "\(date) — \(name)" }
            return "\(date) — \(name): \(notes)"
        }
        .joined(separator: "\n")
    }
}

/// Floating sparkles over the screen (top trailing), not the menu bar.
struct MobileBonsAIHelperOverlay: ViewModifier {
    var pageTitle: String
    var treeID: UUID? = nil

    func body(content: Content) -> some View {
        content.overlay(alignment: .topTrailing) {
            MobileBonsAIHelperButton(pageTitle: pageTitle, treeID: treeID)
                .padding(.top, FaloSpacing.small)
                .padding(.trailing, FaloSpacing.medium)
        }
    }
}

extension View {
    func mobileBonsAIHelperOverlay(pageTitle: String, treeID: UUID? = nil) -> some View {
        modifier(MobileBonsAIHelperOverlay(pageTitle: pageTitle, treeID: treeID))
    }
}
