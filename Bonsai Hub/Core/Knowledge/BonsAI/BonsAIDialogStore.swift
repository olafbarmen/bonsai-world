//
//  BonsAIDialogStore.swift
//  Bonsai World
//
//  BonsAI dialogs (ChatGPT-style list). Live on-device; CloudKit text sync when
//  Keep on both devices is on. Photos stay local unless Save to Images.
//

import Foundation
import Observation

struct BonsAIStoredMessage: Identifiable, Codable, Equatable, Sendable {
    enum Role: String, Codable, Sendable {
        case grower
        case bonsai
    }

    var id: UUID
    var role: Role
    var text: String
    /// File name under the dialog folder, e.g. "<uuid>.jpg".
    var imageFileName: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        role: Role,
        text: String,
        imageFileName: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.role = role
        self.text = text
        self.imageFileName = imageFileName
        self.createdAt = createdAt
    }
}

struct BonsAIDialog: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var treeID: UUID?
    /// Grower wants this dialog on Mac and iPhone (CloudKit text sync).
    var wantsLibrarySync: Bool
    var messages: [BonsAIStoredMessage]

    init(
        id: UUID = UUID(),
        title: String = "New dialog",
        createdAt: Date = .now,
        updatedAt: Date = .now,
        treeID: UUID? = nil,
        wantsLibrarySync: Bool = false,
        messages: [BonsAIStoredMessage] = []
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.treeID = treeID
        self.wantsLibrarySync = wantsLibrarySync
        self.messages = messages
    }

    var previewLine: String {
        let last = messages.last(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
        let text = last?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if text.isEmpty { return "Empty dialog" }
        return String(text.prefix(80))
    }
}

@MainActor
@Observable
final class BonsAIDialogStore {
    static let shared = BonsAIDialogStore()

    private(set) var dialogs: [BonsAIDialog] = []
    var selectedDialogID: UUID?

    private let fileManager: FileManager
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private static let folderName = "Bonsai World BonsAI Dialogs"
    private static let indexFileName = "Dialogs.json"

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
        reload()
    }

    var selectedDialog: BonsAIDialog? {
        guard let selectedDialogID else { return nil }
        return dialogs.first { $0.id == selectedDialogID }
    }

    var rootURL: URL {
        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return support.appendingPathComponent(Self.folderName, isDirectory: true)
    }

    private var indexURL: URL {
        rootURL.appendingPathComponent(Self.indexFileName)
    }

    func dialogFolderURL(id: UUID) -> URL {
        rootURL.appendingPathComponent(id.uuidString, isDirectory: true)
    }

    func reload() {
        try? fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
        guard fileManager.fileExists(atPath: indexURL.path),
              let data = try? Data(contentsOf: indexURL),
              let decoded = try? decoder.decode([BonsAIDialog].self, from: data)
        else {
            dialogs = []
            selectedDialogID = nil
            return
        }
        dialogs = decoded.sorted { $0.updatedAt > $1.updatedAt }
        if let selectedDialogID, dialogs.contains(where: { $0.id == selectedDialogID }) {
            return
        }
        selectedDialogID = dialogs.first?.id
    }

    @discardableResult
    func createDialog(title: String? = nil, treeID: UUID? = nil) -> BonsAIDialog {
        let name = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let dialog = BonsAIDialog(
            title: (name?.isEmpty == false) ? name! : "New dialog",
            treeID: treeID
        )
        try? fileManager.createDirectory(at: dialogFolderURL(id: dialog.id), withIntermediateDirectories: true)
        dialogs.insert(dialog, at: 0)
        selectedDialogID = dialog.id
        persistIndex()
        return dialog
    }

    func select(_ id: UUID?) {
        selectedDialogID = id
    }

    func deleteDialog(id: UUID) {
        let wasSynced = dialogs.first(where: { $0.id == id })?.wantsLibrarySync == true
        dialogs.removeAll { $0.id == id }
        try? fileManager.removeItem(at: dialogFolderURL(id: id))
        if selectedDialogID == id {
            selectedDialogID = dialogs.first?.id
        }
        persistIndex()
        if wasSynced {
            BonsAIDialogCloudBridge.enqueue(dialogID: id, deleted: true)
        }
    }

    func setWantsLibrarySync(_ wants: Bool, for id: UUID) {
        guard let index = dialogs.firstIndex(where: { $0.id == id }) else { return }
        dialogs[index].wantsLibrarySync = wants
        dialogs[index].updatedAt = .now
        persistIndex()
        // B1: turning Keep off stops new sync but does not delete the other device’s copy.
        if wants {
            BonsAIDialogCloudBridge.enqueue(dialogID: id, deleted: false)
        }
    }

    func rename(_ id: UUID, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = dialogs.firstIndex(where: { $0.id == id }) else { return }
        dialogs[index].title = trimmed
        dialogs[index].updatedAt = .now
        persistIndex()
        if dialogs[index].wantsLibrarySync {
            BonsAIDialogCloudBridge.enqueue(dialogID: id, deleted: false)
        }
    }

    func appendMessage(
        dialogID: UUID,
        role: BonsAIStoredMessage.Role,
        text: String,
        imageJPEG: Data?
    ) {
        guard let index = dialogs.firstIndex(where: { $0.id == dialogID }) else { return }
        var fileName: String?
        if let imageJPEG, !imageJPEG.isEmpty {
            let name = "\(UUID().uuidString).jpg"
            let folder = dialogFolderURL(id: dialogID)
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            let url = folder.appendingPathComponent(name)
            try? imageJPEG.write(to: url, options: .atomic)
            fileName = name
        }
        let message = BonsAIStoredMessage(role: role, text: text, imageFileName: fileName)
        dialogs[index].messages.append(message)
        dialogs[index].updatedAt = .now
        if dialogs[index].title == "New dialog",
           role == .grower,
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            dialogs[index].title = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48))
        }
        let updated = dialogs.remove(at: index)
        dialogs.insert(updated, at: 0)
        persistIndex()
        if updated.wantsLibrarySync {
            BonsAIDialogCloudBridge.enqueue(dialogID: dialogID, deleted: false)
        }
    }

    func imageJPEG(dialogID: UUID, fileName: String?) -> Data? {
        guard let fileName, !fileName.isEmpty else { return nil }
        let url = dialogFolderURL(id: dialogID).appendingPathComponent(fileName)
        return try? Data(contentsOf: url)
    }

    func latestImageJPEG(dialogID: UUID) -> Data? {
        guard let dialog = dialogs.first(where: { $0.id == dialogID }) else { return nil }
        for message in dialog.messages.reversed() {
            if let data = imageJPEG(dialogID: dialogID, fileName: message.imageFileName) {
                return data
            }
        }
        return nil
    }

    private func persistIndex() {
        try? fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)
        guard let data = try? encoder.encode(dialogs) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }

    /// Text-only payloads for CloudKit (photo files stay on the device that made them).
    func cloudSyncPayloads() -> [LibraryCloudBonsAIDialogPayload] {
        dialogs.filter(\.wantsLibrarySync).compactMap { dialog in
            guard let data = encodeTextOnly(dialog) else { return nil }
            return LibraryCloudBonsAIDialogPayload(
                dialogID: dialog.id,
                modifiedAt: dialog.updatedAt,
                deleted: false,
                jsonData: data
            )
        }
    }

    func applyRemoteCloudPayloads(_ payloads: [LibraryCloudBonsAIDialogPayload]) {
        var changed = false
        for payload in payloads {
            if payload.deleted {
                if dialogs.contains(where: { $0.id == payload.dialogID }) {
                    dialogs.removeAll { $0.id == payload.dialogID }
                    try? fileManager.removeItem(at: dialogFolderURL(id: payload.dialogID))
                    if selectedDialogID == payload.dialogID {
                        selectedDialogID = dialogs.first?.id
                    }
                    changed = true
                }
                continue
            }
            guard let data = payload.jsonData,
                  var remote = try? decoder.decode(BonsAIDialog.self, from: data)
            else { continue }
            // Synced copy is always Keep-on; photos are not in the payload.
            remote.wantsLibrarySync = true
            remote.messages = remote.messages.map { message in
                var copy = message
                copy.imageFileName = nil
                return copy
            }
            if let index = dialogs.firstIndex(where: { $0.id == remote.id }) {
                if remote.updatedAt >= dialogs[index].updatedAt {
                    // Keep any local-only photo file names the remote stripped.
                    let localPhotos = Dictionary(
                        uniqueKeysWithValues: dialogs[index].messages.compactMap { message -> (UUID, String)? in
                            guard let name = message.imageFileName else { return nil }
                            return (message.id, name)
                        }
                    )
                    remote.messages = remote.messages.map { message in
                        var copy = message
                        if copy.imageFileName == nil, let name = localPhotos[message.id] {
                            copy.imageFileName = name
                        }
                        return copy
                    }
                    dialogs[index] = remote
                    changed = true
                }
            } else {
                dialogs.append(remote)
                changed = true
            }
        }
        if changed {
            dialogs.sort { $0.updatedAt > $1.updatedAt }
            persistIndex()
        }
    }

    private func encodeTextOnly(_ dialog: BonsAIDialog) -> Data? {
        var copy = dialog
        copy.messages = copy.messages.map { message in
            var m = message
            m.imageFileName = nil
            return m
        }
        return try? encoder.encode(copy)
    }
}

enum BonsAIDialogStorageCopy {
    /// White-box / Add-on notice (Markdown). Button label is **Use API**.
    static let noticeParagraphs: [String] = [
        "**Chat is free by default.** On Mac, it uses Apple Intelligence unless you select **Use API**. Your add-on API key is used only for API chats or image generation.",
        "**Dialogs stay on this device** unless you select **Keep on both devices** — then the text syncs via iCloud. Photos sync only after **Save to Images**. Turning Keep off stops sync but leaves copies already on each device.",
        "Select **Save to Images** to keep a photo in your library.",
        "To generate or edit images, choose **OpenAI** in **Add-on** and add an API key. Switch back to Claude for chat. Images always use your saved OpenAI key; Claude can’t generate them."
    ]

    /// Legacy single-line aliases (Add-on sections that still list them separately).
    static let freeFirstNotice = noticeParagraphs[0]
    static let deviceOnlySummary = noticeParagraphs[1]
    static let saveToImages = noticeParagraphs[2]
    static let imageGenerationNotice = noticeParagraphs[3]
    static let syncOptIn = noticeParagraphs[1]
}
