//
//  BonsAICloudClient.swift
//  Bonsai World
//
//  OpenAI + Anthropic vision chat for BonsAI when an API key is set.
//

import Foundation

enum BonsAICloudClient {
    static func reply(
        prompt: String,
        imageJPEG: Data?,
        priorTurns: [BonsAITurn] = [],
        context: BonsAIContext,
        provider: BonsAIAPIProvider = BonsAIAPIConfiguration.provider
    ) async throws -> BonsAIReply {
        guard let apiKey = BonsAIAPIConfiguration.apiKey(for: provider)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !apiKey.isEmpty
        else {
            return BonsAIReply(
                text: "No \(provider.title) API key yet. Add one in My World → Catalog → Add-on (choose \(provider.title), paste the key).",
                annotatedJPEG: nil,
                showsOpenAddOn: true
            )
        }

        let model = BonsAIAPIConfiguration.resolvedModelID(for: provider)
        let priorGrower = priorTurns.compactMap { $0.role == .grower ? $0.text : nil }
        let wantsMarks = imageJPEG != nil && BonsAIPhotoAnnotationParsing.wantsMarkup(
            prompt: prompt,
            priorGrowerTexts: priorGrower
        )
        let history = BonsAIPhotoAnnotationParsing.conversationBlock(priorTurns: priorTurns)
        var userText = BonsAIKnowledgeSupport.enrichedPrompt(prompt: prompt, tree: context.tree)
        if !history.isEmpty {
            userText = history + "\n\nLatest grower message:\n" + userText
        }
        if imageJPEG != nil {
            userText += "\n\nA photo is attached to this message. Use what you see in that photo."
        }
        if wantsMarks {
            userText += """


            After your advice, on a new line write exactly \(BonsAIPhotoAnnotationParsing.marksPrefix) then JSON only:
            {"marks":[{"kind":"circle","x":0.5,"y":0.4,"label":"short"},{"kind":"arrow","x":0.3,"y":0.6,"x2":0.45,"y2":0.5,"label":"wire"}]}
            Use 2–5 marks. x,y are 0…1 from the top-left of the photo. Labels max 4 words in the language of the question. Do not say you cannot illustrate or cannot generate an image — the app draws marks on the photo. Do not ask for a photo — it is already attached. Never write MARKS_JSON without the JSON object on the same reply.
            """
        }

        let raw = try await complete(
            provider: provider,
            apiKey: apiKey,
            model: model,
            system: context.instructions,
            userText: userText,
            imageJPEG: imageJPEG
        )

        let text = BonsAIPhotoAnnotationParsing.strippingMarksJSON(from: raw)
        var annotated: Data?
        let shouldAnnotate = imageJPEG != nil
            && (wantsMarks || BonsAIPhotoAnnotationParsing.mentionsMarksJSON(raw))
        if shouldAnnotate, let imageJPEG {
            var marks = BonsAIPhotoAnnotationParsing.marks(from: raw)
            if marks.isEmpty {
                marks = await marksOnlyRetry(
                    provider: provider,
                    apiKey: apiKey,
                    model: model,
                    imageJPEG: imageJPEG
                )
            }
            annotated = BonsAIPhotoAnnotator.annotate(jpeg: imageJPEG, marks: marks)
        }
        return BonsAIReply(text: text.isEmpty ? "BonsAI did not answer." : text, annotatedJPEG: annotated)
    }

    private static func marksOnlyRetry(
        provider: BonsAIAPIProvider,
        apiKey: String,
        model: String,
        imageJPEG: Data
    ) async -> [BonsAIPhotoMark] {
        do {
            let raw = try await complete(
                provider: provider,
                apiKey: apiKey,
                model: model,
                system: "You only output JSON marks for a bonsai photo. No prose.",
                userText: BonsAIPhotoAnnotationParsing.marksOnlyInstruction,
                imageJPEG: imageJPEG
            )
            return BonsAIPhotoAnnotationParsing.marks(from: raw)
        } catch {
            return []
        }
    }

    private static func complete(
        provider: BonsAIAPIProvider,
        apiKey: String,
        model: String,
        system: String,
        userText: String,
        imageJPEG: Data?
    ) async throws -> String {
        switch provider {
        case .anthropic:
            return try await anthropicReply(
                apiKey: apiKey,
                model: model,
                system: system,
                userText: userText,
                imageJPEG: imageJPEG
            )
        case .openAI:
            return try await openAIReply(
                apiKey: apiKey,
                model: model,
                system: system,
                userText: userText,
                imageJPEG: imageJPEG
            )
        }
    }

    // MARK: - Anthropic

    private static func anthropicReply(
        apiKey: String,
        model: String,
        system: String,
        userText: String,
        imageJPEG: Data?
    ) async throws -> String {
        var content: [[String: Any]] = []
        if let imageJPEG {
            content.append([
                "type": "image",
                "source": [
                    "type": "base64",
                    "media_type": "image/jpeg",
                    "data": imageJPEG.base64EncodedString()
                ]
            ])
        }
        content.append(["type": "text", "text": userText])

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 2048,
            "system": system,
            "messages": [
                ["role": "user", "content": content]
            ]
        ]

        var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        try throwIfHTTPError(data: data, response: response, provider: "Anthropic")

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let blocks = root["content"] as? [[String: Any]]
        else {
            throw BonsAIEngineError.unavailable("BonsAI could not read the Anthropic reply.")
        }
        recordUsage(
            provider: .anthropic,
            model: model,
            root: root,
            response: response,
            inputKeys: ["input_tokens"],
            outputKeys: ["output_tokens"]
        )
        let texts = blocks.compactMap { block -> String? in
            guard (block["type"] as? String) == "text" else { return nil }
            return block["text"] as? String
        }
        return texts.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - OpenAI

    private static func openAIReply(
        apiKey: String,
        model: String,
        system: String,
        userText: String,
        imageJPEG: Data?
    ) async throws -> String {
        var userContent: [Any] = [
            ["type": "text", "text": userText]
        ]
        if let imageJPEG {
            let url = "data:image/jpeg;base64,\(imageJPEG.base64EncodedString())"
            userContent.append([
                "type": "image_url",
                "image_url": ["url": url]
            ])
        }

        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": userContent]
            ]
        ]

        var request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        try throwIfHTTPError(data: data, response: response, provider: "OpenAI")

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = root["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String
        else {
            throw BonsAIEngineError.unavailable("BonsAI could not read the OpenAI reply.")
        }
        recordUsage(
            provider: .openAI,
            model: model,
            root: root,
            response: response,
            inputKeys: ["prompt_tokens", "input_tokens"],
            outputKeys: ["completion_tokens", "output_tokens"]
        )
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func recordUsage(
        provider: BonsAIAPIProvider,
        model: String,
        root: [String: Any],
        response: URLResponse,
        inputKeys: [String],
        outputKeys: [String]
    ) {
        let usage = root["usage"] as? [String: Any] ?? [:]
        let input = inputKeys.compactMap { usage[$0] as? Int }.first ?? 0
        let output = outputKeys.compactMap { usage[$0] as? Int }.first ?? 0
        let http = response as? HTTPURLResponse
        Task { @MainActor in
            BonsAIAPIUsageMeter.shared.recordUsage(
                provider: provider,
                model: model,
                inputTokens: input,
                outputTokens: output,
                http: http
            )
        }
    }

    private static func throwIfHTTPError(data: Data, response: URLResponse, provider: String) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard !(200...299).contains(http.statusCode) else { return }
        let detail: String
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let error = root["error"] as? [String: Any],
               let message = error["message"] as? String {
                detail = message
            } else if let message = root["message"] as? String {
                detail = message
            } else {
                detail = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            }
        } else {
            detail = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
        }
        throw BonsAIEngineError.unavailable("\(provider): \(detail)")
    }
}
