//
//  BonsAIChatView.swift
//  Bonsai World
//
//  Shared BonsAI page. Mac and iPhone add their own navigation title.
//

import SwiftUI
import UniformTypeIdentifiers

struct BonsAIMessage: Identifiable, Equatable {
    enum Role {
        case grower
        case bonsai
    }

    let id = UUID()
    var role: Role
    var text: String
    var imageJPEG: Data? = nil
}

struct BonsAIChatView: View {
    var context: BonsAIContext

    @State private var acceptedDisclaimer = BonsAIDisclaimer.isAccepted
    @State private var draft = ""
    @State private var pendingJPEG: Data?
    @State private var messages: [BonsAIMessage] = []
    @State private var isResponding = false
    @State private var engine: BonsAIConversationEngine?

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            if acceptedDisclaimer {
                conversation
            } else {
                disclaimer
            }
        }
        .padding(FaloSpacing.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(BonsaiWorldColors.canvas)
    }

    private var disclaimer: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text(BonsAIDisclaimer.title)
                .font(FaloTypography.sectionHeading)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text(BonsAIDisclaimer.body)
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Accept") {
                BonsAIDisclaimer.accept()
                acceptedDisclaimer = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(FaloSpacing.large)
        .frame(maxWidth: 560, alignment: .leading)
        .background(BonsaiWorldColors.surface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
    }

    private var conversation: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            Text(BonsAIDisclaimer.reminder)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if let tree = context.tree {
                Text("Tree · \(tree.name)")
                    .font(FaloTypography.cardRowTitle)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }

            if let unavailable = BonsAIAvailability.current.unavailableMessage {
                Text(unavailable)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                if let pendingJPEG {
                    pendingPhoto(pendingJPEG)
                }

                HStack(alignment: .bottom, spacing: FaloSpacing.small) {
                    TextField("Ask BonsAI", text: $draft, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...4)
                        .disabled(isResponding)
                        .onSubmit(ask)
                        .onChange(of: draft) { _, newValue in
                            absorbImagePath(in: newValue)
                        }
                        .bonsaiImagePaste { providers in
                            Task { await attachPastedImage(providers) }
                        }
                    Button("Ask", action: ask)
                        .buttonStyle(.borderedProminent)
                        .disabled(!canAsk)
                }

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: FaloSpacing.small) {
                            ForEach(messagesNewestPairFirst) { message in
                                messageRow(message)
                                    .id(message.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .onChange(of: messages.count) { _, _ in
                        if let newestQuestion = messages.last(where: { $0.role == .grower }) {
                            proxy.scrollTo(newestQuestion.id, anchor: .top)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// Newest question sits under the field, with its answer directly below.
    private var messagesNewestPairFirst: [BonsAIMessage] {
        var pairs: [[BonsAIMessage]] = []
        var index = 0
        while index < messages.count {
            let current = messages[index]
            if current.role == .grower, index + 1 < messages.count, messages[index + 1].role == .bonsai {
                pairs.append([current, messages[index + 1]])
                index += 2
            } else {
                pairs.append([current])
                index += 1
            }
        }
        return pairs.reversed().flatMap { $0 }
    }

    private var canAsk: Bool {
        guard !isResponding else { return false }
        if pendingJPEG != nil { return true }
        return !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func pendingPhoto(_ jpeg: Data) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            photoView(jpeg)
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

    @ViewBuilder
    private func photoView(_ jpeg: Data) -> some View {
        if let cgImage = BonsAIImageCodec.cgImage(from: jpeg) {
            Image(decorative: cgImage, scale: 1, orientation: .up)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 220, maxHeight: 180)
                .clipShape(RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
                .accessibilityLabel("Photo")
        }
    }

    private func messageRow(_ message: BonsAIMessage) -> some View {
        let isGrower = message.role == .grower
        return HStack {
            if isGrower { Spacer(minLength: FaloSpacing.large) }
            VStack(alignment: isGrower ? .trailing : .leading, spacing: FaloSpacing.small) {
                if let jpeg = message.imageJPEG {
                    photoView(jpeg)
                }
                if !message.text.isEmpty {
                    Text(message.text)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .textSelection(.enabled)
                }
            }
            .padding(FaloSpacing.medium)
            .background(
                isGrower ? BonsaiWorldColors.accent.opacity(0.16) : BonsaiWorldColors.surface,
                in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
            )
            if !isGrower { Spacer(minLength: FaloSpacing.large) }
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
        let prompt = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let photo = pendingJPEG
        guard !isResponding, photo != nil || !prompt.isEmpty else { return }
        draft = ""
        pendingJPEG = nil
        messages.append(BonsAIMessage(role: .grower, text: prompt, imageJPEG: photo))
        isResponding = true
        let engine = engine ?? BonsAIConversationEngine(context: context)
        self.engine = engine
        Task { @MainActor in
            let reply: String
            do {
                let text = try await engine.reply(to: prompt, imageJPEG: photo)
                reply = text.trimmingCharacters(in: .whitespacesAndNewlines)
            } catch let error as BonsAIEngineError {
                reply = error.errorDescription
                    ?? "BonsAI could not answer."
            } catch {
                // Framework aborts must never reach here; still never rethrow.
                reply = error.localizedDescription.isEmpty
                    ? "BonsAI could not answer. Try again."
                    : error.localizedDescription
            }
            messages.append(
                BonsAIMessage(
                    role: .bonsai,
                    text: reply.isEmpty ? "BonsAI did not answer." : reply
                )
            )
            isResponding = false
        }
    }
}

private extension View {
    @ViewBuilder
    func bonsaiImagePaste(_ action: @escaping ([NSItemProvider]) -> Void) -> some View {
        #if os(macOS)
        self.onPasteCommand(
            of: [.image, .png, .jpeg, .heic, .tiff, .fileURL],
            perform: action
        )
        #else
        self
        #endif
    }
}
