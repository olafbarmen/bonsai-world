//
//  BonsAIEngine.swift
//  Bonsai World
//
//  V1 talks to the on-device Apple foundation model.
//  A later model can replace ``BonsAIConversationEngine`` without changing the page.
//

import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum BonsAIAvailability: Equatable {
    case ready
    case unavailable(String)

    var unavailableMessage: String? {
        switch self {
        case .ready: nil
        case .unavailable(let message): message
        }
    }

    static var current: BonsAIAvailability {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            return SystemLanguageModel.default.bonsaiAvailability
        }
        #endif
        return .unavailable("BonsAI needs iOS 26 or macOS 26 with Apple Intelligence.")
    }
}

enum BonsAIEngineError: LocalizedError {
    case emptyPrompt
    case unreadablePhoto
    case unavailable(String)

    var errorDescription: String? {
        switch self {
        case .emptyPrompt:
            nil
        case .unreadablePhoto:
            "BonsAI could not read that photo."
        case .unavailable(let message):
            message
        }
    }
}

enum BonsAIPhotoSupport {
    /// Apple opens photos to the on-device model in OS 27.
    static var modelCanSeePhotos: Bool {
        if #available(iOS 27.0, macOS 27.0, *) {
            return true
        }
        return false
    }

    static let needsNewerSystem = "BonsAI can show the photo here. Looking at it needs macOS 27 or iOS 27."
}

/// One on-device conversation. Create a new engine when the tree context changes.
@MainActor
final class BonsAIConversationEngine {
    private let context: BonsAIContext
    private var live: AnyObject?

    init(context: BonsAIContext) {
        self.context = context
    }

    func reply(to prompt: String, imageJPEG: Data?) async throws -> String {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let photo = imageJPEG.flatMap { $0.isEmpty ? nil : $0 }
        guard photo != nil || !trimmed.isEmpty else { throw BonsAIEngineError.emptyPrompt }
        if let message = BonsAIAvailability.current.unavailableMessage {
            throw BonsAIEngineError.unavailable(message)
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            do {
                return try await liveSession().reply(to: trimmed, imageJPEG: photo)
            } catch {
                live = nil
                throw BonsAIEngineError.unavailable(BonsAIGenerationFailure.message(for: error))
            }
        }
        #endif
        throw BonsAIEngineError.unavailable("BonsAI needs iOS 26 or macOS 26 with Apple Intelligence.")
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, macOS 26.0, *)
    private func liveSession() -> BonsAILiveSession {
        if let existing = live as? BonsAILiveSession {
            return existing
        }
        let created = BonsAILiveSession(context: context)
        live = created
        return created
    }
    #endif
}

#if canImport(FoundationModels)
@available(iOS 26.0, macOS 26.0, *)
private enum BonsAIGenerationFailure {
    static func message(for error: Error) -> String {
        if let described = (error as? LocalizedError)?.errorDescription,
           described == BonsAIPhotoSupport.needsNewerSystem || described == BonsAIEngineError.unreadablePhoto.errorDescription {
            return described
        }
        if #available(iOS 27.0, macOS 27.0, *) {
            if let cloud = error as? PrivateCloudComputeLanguageModel.Error {
                switch cloud {
                case .networkFailure:
                    return "BonsAI couldn't reach Apple's model. Check the connection and try again."
                case .quotaLimitReached:
                    return "BonsAI has reached today's limit on this iPhone. iCloud+ raises the daily limit."
                case .serviceUnavailable:
                    return "BonsAI's larger model is busy. Try again shortly."
                @unknown default:
                    return "BonsAI's larger model couldn't answer. Try again."
                }
            }
        }
        guard let generation = error as? LanguageModelSession.GenerationError else {
            return "BonsAI couldn't answer on this device. Apple Intelligence may still be downloading, or this language isn't supported yet. Norwegian needs iOS 27."
        }
        switch generation {
        case .exceededContextWindowSize:
            return "That was too long for BonsAI. Ask a shorter question."
        case .assetsUnavailable:
            return "BonsAI can't reach Apple Intelligence on this device yet. Turn it on and wait until the download finishes. Norwegian needs iOS 27. The Simulator uses the Mac's model."
        case .unsupportedLanguageOrLocale:
            return "BonsAI isn't available for this device language yet. Norwegian needs iOS 27."
        case .rateLimited:
            return "BonsAI needs a moment. Try again shortly."
        case .refusal:
            return "BonsAI declined that question."
        case .guardrailViolation:
            return "BonsAI can't answer that."
        case .decodingFailure, .unsupportedGuide, .concurrentRequests:
            return "BonsAI couldn't answer. Try again."
        @unknown default:
            return "BonsAI couldn't answer. Try again."
        }
    }
}

@available(iOS 26.0, macOS 26.0, *)
private final class BonsAILiveSession {
    private let session: LanguageModelSession
    /// Keeps the cloud model alive for the session.
    private let cloudModel: AnyObject?

    init(context: BonsAIContext) {
        if #available(iOS 27.0, macOS 27.0, *) {
            let cloud = PrivateCloudComputeLanguageModel()
            if cloud.isAvailable {
                cloudModel = cloud
                session = LanguageModelSession(model: cloud, instructions: context.instructions)
                return
            }
        }
        cloudModel = nil
        session = LanguageModelSession(instructions: context.instructions)
    }

    func reply(to prompt: String, imageJPEG: Data?) async throws -> String {
        guard let imageJPEG else {
            let response = try await session.respond(to: prompt)
            return response.content
        }
        if #available(iOS 27.0, macOS 27.0, *) {
            guard let cgImage = BonsAIImageCodec.cgImage(from: imageJPEG) else {
                throw BonsAIEngineError.unreadablePhoto
            }
            let question = prompt.isEmpty
                ? "Look at this photo. Say what you can see that matters for a bonsai, and where you are unsure."
                : prompt
            let built = Prompt {
                question
                Attachment(cgImage)
            }
            let response = try await session.respond(to: built)
            return response.content
        }
        guard !prompt.isEmpty else {
            throw BonsAIEngineError.unavailable(BonsAIPhotoSupport.needsNewerSystem)
        }
        let response = try await session.respond(to: prompt)
        let answer = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        return BonsAIPhotoSupport.needsNewerSystem + "\n\n" + answer
    }
}

@available(iOS 26.0, macOS 26.0, *)
private extension SystemLanguageModel {
    var bonsaiAvailability: BonsAIAvailability {
        switch availability {
        case .available:
            if supportsLocale(.current) {
                return .ready
            }
            return .unavailable("BonsAI is not available for this device language yet. Apple Intelligence needs a supported language.")
        case .unavailable(.deviceNotEligible):
            return .unavailable("BonsAI needs a device with Apple Intelligence.")
        case .unavailable(.appleIntelligenceNotEnabled):
            return .unavailable("Turn on Apple Intelligence in Settings to use BonsAI.")
        case .unavailable(.modelNotReady):
            return .unavailable("Apple Intelligence is still downloading. BonsAI will be ready when that finishes.")
        @unknown default:
            return .unavailable("BonsAI is not available on this device.")
        }
    }
}
#endif
