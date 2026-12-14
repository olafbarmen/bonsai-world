//
//  BonsAIChatView.swift
//  Bonsai World
//
//  Shared BonsAI conversation pane. Mac and iPhone hosts add chrome / dialog list.
//  Layout must NOT report a tall intrinsic height — that expands the Mac window.
//

import SwiftUI
import UniformTypeIdentifiers
#if os(iOS)
import PhotosUI
import UIKit
#endif

struct BonsAIMessage: Identifiable, Equatable {
    enum Role {
        case grower
        case bonsai
    }

    let id: UUID
    var role: Role
    var text: String
    var imageJPEG: Data? = nil
    var showsOpenAddOn: Bool = false

    init(
        id: UUID = UUID(),
        role: Role,
        text: String,
        imageJPEG: Data? = nil,
        showsOpenAddOn: Bool = false
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.imageJPEG = imageJPEG
        self.showsOpenAddOn = showsOpenAddOn
    }
}

struct BonsAIChatView: View {
    var context: BonsAIContext
    var dialogID: UUID? = nil
    var store: BonsAIDialogStore? = nil
    /// When set, Add photo prefers this tree’s gallery (AP2); otherwise Images catalog.
    var libraryTreeID: UUID? = nil
    /// Opens My World → Catalog → Add-on. Nil hides the Open Add-on control.
    var onOpenAddOn: (() -> Void)? = nil
    /// Saves a chat photo into Media → Images.
    var onSaveImageToLibrary: ((Data) -> Void)? = nil
    /// Keep on both devices — shown under Ask with Use API when set.
    var keepOnBothDevices: Binding<Bool>? = nil
    /// Draft lives on a class so remounts cannot wipe typing (Edit Collection pattern).
    @Bindable var compose: BonsAIComposeSession

    @State private var acceptedDisclaimer = BonsAIDisclaimer.isAccepted
    @State private var messages: [BonsAIMessage] = []
    @State private var isResponding = false
    @State private var engine: BonsAIConversationEngine?
    /// Generated or annotated image — ask before Save to Images (library sync).
    @State private var pendingSaveJPEG: Data?
    @State private var showLibraryPhotoPicker = false
    #if os(iOS)
    @State private var photoPickerItem: PhotosPickerItem?
    @State private var showExternalPhotosPicker = false
    #endif

    private let bottomAnchorID = "bonsai-chat-bottom"

    private var isEmptyConversation: Bool {
        messages.isEmpty && !isResponding
    }

    var body: some View {
        Group {
            if acceptedDisclaimer {
                #if os(iOS)
                conversationFlexible
                #else
                GeometryReader { proxy in
                    conversation(height: proxy.size.height, width: proxy.size.width)
                }
                #endif
            } else {
                #if os(iOS)
                disclaimer
                    .padding(FaloSpacing.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                #else
                GeometryReader { proxy in
                    disclaimer
                        .padding(FaloSpacing.large)
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                }
                #endif
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(BonsaiWorldColors.canvas)
        .onAppear {
            loadMessagesFromStore()
        }
        .onChange(of: dialogID) { _, _ in
            engine = nil
            loadMessagesFromStore()
        }
        .confirmationDialog(
            "Save this image to Images?",
            isPresented: Binding(
                get: { pendingSaveJPEG != nil },
                set: { if !$0 { pendingSaveJPEG = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Save to Images") {
                if let jpeg = pendingSaveJPEG {
                    onSaveImageToLibrary?(jpeg)
                }
                pendingSaveJPEG = nil
            }
            Button("Not now", role: .cancel) {
                pendingSaveJPEG = nil
            }
        } message: {
            Text("Images sync with your library. Chat photos stay on this device unless you save them.")
        }
        .sheet(isPresented: $showLibraryPhotoPicker) {
            #if os(iOS)
            NavigationStack {
                BonsAILibraryPhotoPicker(
                    treeID: libraryTreeID,
                    onSelectJPEG: { jpeg in
                        compose.pendingJPEG = jpeg
                    },
                    onPickExternal: {
                        showExternalPhotosPicker = true
                    }
                )
            }
            #else
            BonsAILibraryPhotoPicker(
                treeID: libraryTreeID,
                onSelectJPEG: { jpeg in
                    compose.pendingJPEG = jpeg
                },
                onPickExternal: {
                    Task { await attachPhotoFromFilePicker() }
                }
            )
            .frame(minWidth: 520, minHeight: 480)
            #endif
        }
        #if os(iOS)
        .photosPicker(
            isPresented: $showExternalPhotosPicker,
            selection: $photoPickerItem,
            matching: .images,
            photoLibrary: .shared()
        )
        .onChange(of: photoPickerItem) { _, item in
            Task { await attachPickedPhoto(item) }
        }
        #endif
    }

    /// Scrollable chat + Ask row without GeometryReader (nested GR blanked Mac BonsAI).
    private var conversationFlexible: some View {
        VStack(alignment: .leading, spacing: 0) {
            #if os(macOS)
            if isEmptyConversation {
                VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                    Text(BonsAIDisclaimer.reminder)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    if let tree = context.tree {
                        Text("Tree · \(tree.name)")
                            .font(FaloTypography.cardRowTitle)
                            .foregroundStyle(BonsaiWorldColors.textPrimary)
                    }
                    Text("Ask BonsAI about your trees, care, or a photo.")
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                    apiChoiceNote
                    composer
                    Spacer(minLength: 0)
                }
                .padding(FaloSpacing.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                macFilledConversation
            }
            #else
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                        Text(BonsAIDisclaimer.reminder)
                            .font(FaloTypography.caption)
                            .foregroundStyle(BonsaiWorldColors.textSecondary)

                        if let tree = context.tree {
                            Text("Tree · \(tree.name)")
                                .font(FaloTypography.cardRowTitle)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                        }

                        if isEmptyConversation {
                            Text("Ask BonsAI about your trees, care, or a photo.")
                                .font(FaloTypography.body)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                            apiChoiceNote
                        } else {
                            LazyVStack(alignment: .leading, spacing: FaloSpacing.small) {
                                ForEach(messages) { message in
                                    messageRow(message)
                                        .id(message.id)
                                }
                                if isResponding {
                                    Text("BonsAI is thinking…")
                                        .font(FaloTypography.caption)
                                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.vertical, FaloSpacing.xSmall)
                                }
                                Color.clear
                                    .frame(height: 1)
                                    .id(bottomAnchorID)
                            }
                        }
                    }
                    .padding(FaloSpacing.large)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                // Do not use scrollDismissesKeyboard here — it steals focus from Ask
                // when the composer (toggles under the field) resizes with the keyboard.
                .onChange(of: messages.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: isResponding) { _, _ in
                    scrollToBottom(proxy)
                }
            }

            composer
                .padding(.horizontal, FaloSpacing.large)
                .padding(.vertical, FaloSpacing.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .background(BonsaiWorldColors.canvas)
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    #if os(macOS)
    private var macFilledConversation: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: FaloSpacing.medium) {
                Text(BonsAIDisclaimer.reminder)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                if let tree = context.tree {
                    Text("Tree · \(tree.name)")
                        .font(FaloTypography.cardRowTitle)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                }
                composer
            }
            .padding(FaloSpacing.large)
            .fixedSize(horizontal: false, vertical: true)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: FaloSpacing.small) {
                        ForEach(messages) { message in
                            messageRow(message)
                                .id(message.id)
                        }
                        if isResponding {
                            Text("BonsAI is thinking…")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, FaloSpacing.xSmall)
                        }
                        Color.clear
                            .frame(height: 1)
                            .id(bottomAnchorID)
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.horizontal, FaloSpacing.large)
                    .padding(.bottom, FaloSpacing.small)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .onChange(of: messages.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: isResponding) { _, _ in
                    scrollToBottom(proxy)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    #endif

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
            Spacer(minLength: 0)
        }
        .frame(maxWidth: 560, alignment: .leading)
        .padding(FaloSpacing.large)
        .background(BonsaiWorldColors.surface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
    }

    private func conversation(height: CGFloat, width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.medium) {
            #if os(iOS)
            Text(BonsAIDisclaimer.reminder)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)

            if let tree = context.tree {
                Text("Tree · \(tree.name)")
                    .font(FaloTypography.cardRowTitle)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            #endif

            #if os(iOS)
            // Composer at bottom on phone — top placement + Mac roundedBorder broke typing on Simulator.
            conversationBody
            composer
            #else
            macInfoCard
            conversationBody
                .padding(.horizontal, FaloSpacing.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            composer
                .padding(.horizontal, FaloSpacing.large)
                .padding(.bottom, FaloSpacing.large)
            #endif
        }
        #if os(iOS)
        .padding(FaloSpacing.large)
        #endif
        .frame(width: width, height: height, alignment: .topLeading)
    }

    #if os(macOS)
    /// Intro stays in a card. The gap under it is the dialog; Ask sits at the bottom.
    private var macInfoCard: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text(BonsAIDisclaimer.reminder)
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            if let tree = context.tree {
                Text("Tree · \(tree.name)")
                    .font(FaloTypography.cardRowTitle)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
            }
            Text("Ask BonsAI about your trees, care, or a photo.")
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            Text(.init(BonsAIDialogStorageCopy.freeFirstNotice))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let freeNote = BonsAIAvailability.freePathMessage {
                Text(freeNote)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(FaloSpacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            BonsaiWorldColors.surface,
            in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
        )
        .padding(FaloSpacing.large)
        .fixedSize(horizontal: false, vertical: true)
    }
    #endif

    @ViewBuilder
    private var conversationBody: some View {
        if isEmptyConversation {
            #if os(iOS)
            Text("Ask BonsAI about your trees, care, or a photo.")
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
            apiChoiceNote
            Spacer(minLength: 0)
            #else
            Spacer(minLength: 0)
            #endif
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: FaloSpacing.small) {
                        ForEach(messages) { message in
                            messageRow(message)
                                .id(message.id)
                        }
                        if isResponding {
                            Text("BonsAI is thinking…")
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, FaloSpacing.xSmall)
                        }
                        Color.clear
                            .frame(height: 1)
                            .id(bottomAnchorID)
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.bottom, FaloSpacing.small)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .onChange(of: messages.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: isResponding) { _, _ in
                    scrollToBottom(proxy)
                }
            }
        }
    }

    @ViewBuilder
    private var apiChoiceNote: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            #if os(macOS)
            Text(.init(BonsAIDialogStorageCopy.freeFirstNotice))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let freeNote = BonsAIAvailability.freePathMessage {
                Text(freeNote)
                    .font(FaloTypography.caption)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            #else
            Text(.init("To use BonsAI, select **Use API** and add a Claude or OpenAI key in **Add-on**. If you also use Bonsai World on Mac, library sync still works without a key. **Use API** is for one Ask, then turns off again."))
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            #endif

            if let onOpenAddOn {
                openAddOnButton(onOpenAddOn)
            }
        }
        .frame(maxWidth: 560, alignment: .leading)
    }

    @ViewBuilder
    private func openAddOnButton(_ action: @escaping () -> Void) -> some View {
        Button("Open Add-on", action: action)
            #if os(macOS)
            .buttonStyle(.link)
            #else
            .buttonStyle(.borderless)
            .foregroundStyle(BonsaiWorldColors.accent)
            #endif
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            if let pendingJPEG = compose.pendingJPEG {
                pendingPhoto(pendingJPEG)
            }
            HStack(alignment: .center, spacing: FaloSpacing.small) {
                #if os(macOS)
                Button {
                    showLibraryPhotoPicker = true
                } label: {
                    Image(systemName: "photo")
                        .font(.body.weight(.medium))
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(isResponding)
                .help("Add photo")
                .accessibilityLabel("Add photo")

                TextField("Ask BonsAI", text: $compose.draft, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1...4)
                    .frame(minHeight: 36, maxHeight: 88)
                    .disabled(isResponding)
                    .onSubmit(ask)
                    .onChange(of: compose.draft) { _, newValue in
                        absorbImagePath(in: newValue)
                    }
                    .bonsaiImagePaste { providers in
                        Task { await attachPastedImage(providers) }
                    }
                    .accessibilityLabel("Ask BonsAI")
                #else
                Button {
                    showLibraryPhotoPicker = true
                } label: {
                    Image(systemName: "photo")
                        .font(.body.weight(.medium))
                        .foregroundStyle(BonsaiWorldColors.accent)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(isResponding)
                .accessibilityLabel("Add photo")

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
                .disabled(isResponding || !UIPasteboard.general.hasImages)
                .accessibilityLabel("Paste photo")

                MobileAskTextField(
                    text: $compose.draft,
                    placeholder: "Ask BonsAI",
                    isEnabled: !isResponding,
                    onSubmit: ask,
                    onPasteImage: { data in
                        if let jpeg = BonsAIImageCodec.jpegThumbnail(from: data) {
                            compose.pendingJPEG = jpeg
                        }
                    }
                )
                .id("bonsai-mobile-ask-field")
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
                .accessibilityLabel("Ask BonsAI")
                #endif
                Button("Ask", action: ask)
                    .buttonStyle(.borderedProminent)
                    .disabled(!canAsk)
                    .accessibilityLabel("Ask")
            }
            HStack(alignment: .center, spacing: FaloSpacing.medium) {
                #if os(macOS)
                if let onOpenAddOn {
                    openAddOnButton(onOpenAddOn)
                }
                #endif
                if let keepOnBothDevices {
                    Toggle("Keep on both devices", isOn: keepOnBothDevices)
                        #if os(macOS)
                        .toggleStyle(.checkbox)
                        #endif
                        .help("Sync this dialog’s text to Mac and iPhone. Turning off stops sync; copies already there stay.")
                }
                Toggle("Use API", isOn: $compose.useAPI)
                    #if os(macOS)
                    .toggleStyle(.checkbox)
                    #endif
                    .disabled(isResponding)
                    .help("Use Claude or OpenAI credits for this one Ask only.")
                if compose.useAPI {
                    Picker("API", selection: $compose.askAPIProvider) {
                        ForEach(BonsAIAPIProvider.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    #if os(macOS)
                    .pickerStyle(.menu)
                    .frame(maxWidth: 220)
                    #else
                    .pickerStyle(.segmented)
                    #endif
                    .disabled(isResponding)
                    .labelsHidden()
                    .accessibilityLabel("API provider")
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var canAsk: Bool {
        guard !isResponding else { return false }
        if compose.pendingJPEG != nil { return true }
        return !compose.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo(bottomAnchorID, anchor: .bottom)
        }
    }

    private func pendingPhoto(_ jpeg: Data) -> some View {
        HStack(alignment: .center, spacing: FaloSpacing.small) {
            photoView(jpeg, maxWidth: 160, maxHeight: 120)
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

    @ViewBuilder
    private func photoView(_ jpeg: Data, maxWidth: CGFloat = 420, maxHeight: CGFloat = 360) -> some View {
        if let cgImage = BonsAIImageCodec.cgImage(from: jpeg) {
            Image(decorative: cgImage, scale: 1, orientation: .up)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: maxWidth, maxHeight: maxHeight)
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
                    if let onSaveImageToLibrary {
                        Button("Save to Images") {
                            onSaveImageToLibrary(jpeg)
                        }
                        #if os(macOS)
                        .buttonStyle(.link)
                        #else
                        .buttonStyle(.borderless)
                        .foregroundStyle(BonsaiWorldColors.accent)
                        #endif
                    }
                }
                if !message.text.isEmpty {
                    Text(message.text)
                        .font(FaloTypography.body)
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                        .textSelection(.enabled)
                }
                if message.showsOpenAddOn, let onOpenAddOn {
                    openAddOnButton(onOpenAddOn)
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

    private func loadMessagesFromStore() {
        guard let store, let dialogID,
              let dialog = store.dialogs.first(where: { $0.id == dialogID })
        else {
            if store == nil {
                // Ephemeral session (no dialog store wired).
                return
            }
            messages = []
            return
        }
        messages = dialog.messages.map { stored in
            BonsAIMessage(
                id: stored.id,
                role: stored.role == .grower ? .grower : .bonsai,
                text: stored.text,
                imageJPEG: store.imageJPEG(dialogID: dialogID, fileName: stored.imageFileName)
            )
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
        compose.pendingJPEG = found
        let remainder = kept.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        if remainder != text.trimmingCharacters(in: .whitespacesAndNewlines) {
            compose.draft = remainder
        }
    }

    private func attachPastedImage(_ providers: [NSItemProvider]) async {
        guard let jpeg = await BonsAIImageCodec.jpegThumbnail(from: providers) else { return }
        compose.pendingJPEG = jpeg
        absorbImagePath(in: compose.draft)
    }

    #if os(macOS)
    private func attachPhotoFromFilePicker() async {
        do {
            let url = try await MacImagePicker().pickImageFile(
                title: "Add Photo",
                message: "Choose a photo to send with Ask.",
                prompt: "Choose"
            )
            guard let jpeg = BonsAIImageCodec.jpegThumbnail(at: url) else { return }
            compose.pendingJPEG = jpeg
        } catch is ImageFilePickingCancelled {
            return
        } catch {
            return
        }
    }
    #endif

    #if os(iOS)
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
    #endif

    private func ask() {
        let prompt = compose.draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let freshAttach = compose.pendingJPEG
        let photoForAPI = freshAttach
            ?? messages.last(where: { $0.imageJPEG != nil })?.imageJPEG
            ?? (dialogID.flatMap { store?.latestImageJPEG(dialogID: $0) })
        guard !isResponding, photoForAPI != nil || !prompt.isEmpty else { return }
        let askWithAPI = compose.useAPI
        let askProvider = compose.askAPIProvider
        compose.clearAfterAsk()
        let grower = BonsAIMessage(role: .grower, text: prompt, imageJPEG: freshAttach)
        messages.append(grower)
        if let store, let dialogID {
            store.appendMessage(
                dialogID: dialogID,
                role: .grower,
                text: prompt,
                imageJPEG: freshAttach
            )
        }
        isResponding = true
        let priorTurns: [BonsAITurn] = messages.dropLast().suffix(12).map { message in
            BonsAITurn(
                role: message.role == .grower ? .grower : .bonsai,
                text: message.text
            )
        }
        let engine = engine ?? BonsAIConversationEngine(context: context)
        self.engine = engine
        Task { @MainActor in
            let replyText: String
            var annotatedJPEG: Data?
            var showsOpenAddOn = false
            do {
                let reply = try await engine.reply(
                    to: prompt,
                    imageJPEG: photoForAPI,
                    priorTurns: Array(priorTurns),
                    useCloudAPI: askWithAPI,
                    cloudProvider: askProvider
                )
                replyText = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
                annotatedJPEG = reply.annotatedJPEG
                showsOpenAddOn = reply.showsOpenAddOn
            } catch let error as BonsAIEngineError {
                replyText = error.errorDescription
                    ?? "BonsAI could not answer."
            } catch {
                replyText = error.localizedDescription.isEmpty
                    ? "BonsAI could not answer. Try again."
                    : error.localizedDescription
            }
            let text = replyText.isEmpty ? "BonsAI did not answer." : replyText
            messages.append(
                BonsAIMessage(
                    role: .bonsai,
                    text: text,
                    imageJPEG: annotatedJPEG,
                    showsOpenAddOn: showsOpenAddOn
                )
            )
            if let store, let dialogID {
                store.appendMessage(
                    dialogID: dialogID,
                    role: .bonsai,
                    text: text,
                    imageJPEG: annotatedJPEG
                )
            }
            // Ask only for BonsAI-made / marked-up images — not raw paste.
            if let annotatedJPEG, onSaveImageToLibrary != nil {
                pendingSaveJPEG = annotatedJPEG
            }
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
