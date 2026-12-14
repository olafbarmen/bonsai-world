//
//  BonsAIEngine.swift
//  Bonsai World
//
//  V1 talks to the on-device Apple foundation model.
//  A later model can replace ``BonsAIConversationEngine`` without changing the page.
//

import CoreGraphics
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

    /// Soft status for notes only — chat UI stays open (free path or Use API).
    static var current: BonsAIAvailability {
        #if os(iOS)
        return .ready
        #else
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            return SystemLanguageModel.default.bonsaiAvailability
        }
        #endif
        return .ready
        #endif
    }

    static var freePathMessage: String? {
        #if os(iOS)
        return "To use BonsAI, select Use API and add a Claude or OpenAI key in Add-on. If you also use Bonsai World on Mac, library sync still works without a key."
        #else
        if case .unavailable(let message) = current {
            return message + " Or check Use API under Ask."
        }
        return nil
        #endif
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

    /// - Parameters:
    ///   - useCloudAPI: When true, this Ask uses Claude/OpenAI credits. When false, prefer free Apple Intelligence.
    ///   - cloudProvider: Provider for this Ask only (does not change Add-on selection permanently).
    func reply(
        to prompt: String,
        imageJPEG: Data?,
        priorTurns: [BonsAITurn] = [],
        useCloudAPI: Bool = false,
        cloudProvider: BonsAIAPIProvider = .anthropic
    ) async throws -> BonsAIReply {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let photo = imageJPEG.flatMap { $0.isEmpty ? nil : $0 }
        guard photo != nil || !trimmed.isEmpty else { throw BonsAIEngineError.emptyPrompt }

        if BonsAIPhotoAnnotationParsing.wantsImageGeneration(prompt: trimmed) {
            do {
                return try await BonsAIOpenAIImages.reply(
                    prompt: trimmed,
                    imageJPEG: photo,
                    context: context
                )
            } catch let error as BonsAIEngineError {
                throw error
            } catch {
                throw BonsAIEngineError.unavailable(
                    error.localizedDescription.isEmpty
                        ? "BonsAI could not generate that image."
                        : error.localizedDescription
                )
            }
        }

        if useCloudAPI {
            do {
                return try await BonsAICloudClient.reply(
                    prompt: trimmed,
                    imageJPEG: photo,
                    priorTurns: priorTurns,
                    context: context,
                    provider: cloudProvider
                )
            } catch let error as BonsAIEngineError {
                throw error
            } catch {
                throw BonsAIEngineError.unavailable(
                    error.localizedDescription.isEmpty
                        ? "BonsAI could not reach the cloud API."
                        : error.localizedDescription
                )
            }
        }

        #if os(iOS)
        throw BonsAIEngineError.unavailable(
            "To use BonsAI, select Use API and add a Claude or OpenAI key in Add-on. If you also use Bonsai World on Mac, library sync still works without a key."
        )
        #else
        if let message = BonsAIAvailability.current.unavailableMessage {
            throw BonsAIEngineError.unavailable(message + " Or check Use API under Ask.")
        }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            do {
                return try await liveSession().reply(
                    to: trimmed,
                    imageJPEG: photo,
                    priorTurns: priorTurns
                )
            } catch {
                live = nil
                throw BonsAIEngineError.unavailable(BonsAIGenerationFailure.message(for: error))
            }
        }
        #endif
        throw BonsAIEngineError.unavailable(
            "Apple Intelligence is not available. Check Use API under Ask, or add a key in Add-on."
        )
        #endif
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
           described == BonsAIPhotoSupport.needsNewerSystem
            || described == BonsAIEngineError.unreadablePhoto.errorDescription {
            return described
        }
        // Never touch Private Cloud Compute types here — constructing/casting them
        // without Apple’s entitlement has crashed the iPhone on Ask.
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
    private let context: BonsAIContext
    private let session: LanguageModelSession

    init(context: BonsAIContext) {
        self.context = context
        // On-device model only. Private Cloud Compute needs a separate Apple approval
        // and crashed Bonsai World on iPhone when Ask ran without it.
        session = LanguageModelSession(instructions: context.instructions)
    }

    func reply(
        to prompt: String,
        imageJPEG: Data?,
        priorTurns: [BonsAITurn] = []
    ) async throws -> BonsAIReply {
        let history = BonsAIPhotoAnnotationParsing.conversationBlock(priorTurns: priorTurns)
        let priorGrower = priorTurns.compactMap { $0.role == .grower ? $0.text : nil }
        var enriched = BonsAIKnowledgeSupport.enrichedPrompt(prompt: prompt, tree: context.tree)
        if !history.isEmpty {
            enriched = history + "\n\nLatest grower message:\n" + enriched
        }
        guard let imageJPEG else {
            let response = try await session.respond(to: enriched)
            return BonsAIReply(text: response.content)
        }
        if #available(iOS 27.0, macOS 27.0, *) {
            guard let cgImage = BonsAIImageCodec.cgImage(from: imageJPEG) else {
                throw BonsAIEngineError.unreadablePhoto
            }
            let wantsMarks = BonsAIPhotoAnnotationParsing.wantsMarkup(
                prompt: prompt,
                priorGrowerTexts: priorGrower
            )
            let baseQuestion = prompt.isEmpty
                ? "Look at this photo. Say what you can see that matters for a bonsai, and where you are unsure."
                : enriched
            let question: String
            if wantsMarks {
                question = baseQuestion + """


                After your advice, on a new line write exactly \(BonsAIPhotoAnnotationParsing.marksPrefix) then JSON only:
                {"marks":[{"kind":"circle","x":0.5,"y":0.4,"label":"short"},{"kind":"arrow","x":0.3,"y":0.6,"x2":0.45,"y2":0.5,"label":"wire"}]}
                Use 2–5 marks. x,y are 0…1 from the top-left of the photo. Labels max 4 words in the language of the question. Do not say you cannot illustrate. Never write MARKS_JSON without the JSON object on the same reply.
                """
            } else {
                question = baseQuestion
            }
            let built = Prompt {
                question
                Attachment(cgImage)
            }
            let response = try await session.respond(to: built)
            let raw = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            let text = BonsAIPhotoAnnotationParsing.strippingMarksJSON(from: raw)
            var annotated: Data?
            let shouldAnnotate = wantsMarks || BonsAIPhotoAnnotationParsing.mentionsMarksJSON(raw)
            if shouldAnnotate {
                var marks = BonsAIPhotoAnnotationParsing.marks(from: raw)
                annotated = BonsAIPhotoAnnotator.annotate(jpeg: imageJPEG, marks: marks)
                if annotated == nil {
                    annotated = await markupJPEGFallback(imageJPEG, cgImage: cgImage)
                }
            }
            return BonsAIReply(text: text, annotatedJPEG: annotated)
        }
        guard !prompt.isEmpty else {
            throw BonsAIEngineError.unavailable(BonsAIPhotoSupport.needsNewerSystem)
        }
        let response = try await session.respond(to: enriched)
        let answer = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
        return BonsAIReply(text: BonsAIPhotoSupport.needsNewerSystem + "\n\n" + answer)
    }

    @available(iOS 27.0, macOS 27.0, *)
    private func markupJPEGFallback(_ jpeg: Data, cgImage: CGImage) async -> Data? {
        do {
            let built = Prompt {
                BonsAIPhotoAnnotationParsing.marksOnlyInstruction
                Attachment(cgImage)
            }
            let response = try await session.respond(to: built)
            let marks = BonsAIPhotoAnnotationParsing.marks(from: response.content)
            return BonsAIPhotoAnnotator.annotate(jpeg: jpeg, marks: marks)
        } catch {
            return nil
        }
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
