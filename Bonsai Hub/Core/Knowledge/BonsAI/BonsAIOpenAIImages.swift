//
//  BonsAIOpenAIImages.swift
//  Bonsai World
//
//  OpenAI Images (generate / edit). Uses the OpenAI Add-on key — not Claude.
//

import Foundation

enum BonsAIOpenAIImages {
    /// Current Images model (separate from chat model). Prefer Flare for speed.
    static let modelID = "gpt-image-2.6-flare"

    static func reply(
        prompt: String,
        imageJPEG: Data?,
        context: BonsAIContext
    ) async throws -> BonsAIReply {
        guard let apiKey = BonsAIAPIConfiguration.apiKey(for: .openAI)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !apiKey.isEmpty
        else {
            return BonsAIReply(
                text: BonsAIImageGenerationCopy.needOpenAIKey,
                annotatedJPEG: nil,
                showsOpenAddOn: true
            )
        }

        let imagePrompt = buildPrompt(prompt: prompt, context: context, hasSourcePhoto: imageJPEG != nil)
        let jpeg: Data
        if let imageJPEG {
            jpeg = try await edit(apiKey: apiKey, prompt: imagePrompt, imageJPEG: imageJPEG)
        } else {
            jpeg = try await generate(apiKey: apiKey, prompt: imagePrompt)
        }
        Task { @MainActor in
            BonsAIAPIUsageMeter.shared.recordUsage(
                provider: .openAI,
                model: modelID,
                inputTokens: 0,
                outputTokens: 0,
                http: nil
            )
        }
        return BonsAIReply(
            text: BonsAIImageGenerationCopy.successCaption,
            annotatedJPEG: jpeg,
            showsOpenAddOn: false
        )
    }

    private static func buildPrompt(prompt: String, context: BonsAIContext, hasSourcePhoto: Bool) -> String {
        var parts: [String] = []
        if hasSourcePhoto {
            parts.append(
                "Edit this bonsai photo. Keep the same tree, pot, and viewpoint. Apply the grower's request as a realistic finished result."
            )
        } else {
            parts.append("Create a clear, realistic bonsai photograph.")
        }
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            parts.append("Grower request: \(trimmed)")
        }
        if let tree = context.tree {
            parts.append("Tree context: \(tree.name), \(tree.species).")
        }
        return parts.joined(separator: "\n")
    }

    private static func generate(apiKey: String, prompt: String) async throws -> Data {
        let body: [String: Any] = [
            "model": modelID,
            "prompt": prompt,
            "n": 1,
            "size": "1024x1024",
            "output_format": "jpeg"
        ]
        return try await postJSON(
            url: URL(string: "https://api.openai.com/v1/images/generations")!,
            apiKey: apiKey,
            body: body
        )
    }

    private static func edit(apiKey: String, prompt: String, imageJPEG: Data) async throws -> Data {
        let dataURL = "data:image/jpeg;base64,\(imageJPEG.base64EncodedString())"
        let body: [String: Any] = [
            "model": modelID,
            "prompt": prompt,
            "size": "1024x1024",
            "output_format": "jpeg",
            "images": [
                ["image_url": dataURL]
            ]
        ]
        return try await postJSON(
            url: URL(string: "https://api.openai.com/v1/images/edits")!,
            apiKey: apiKey,
            body: body
        )
    }

    private static func postJSON(url: URL, apiKey: String, body: [String: Any]) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            let detail = errorDetail(from: data) ?? "HTTP \(http.statusCode)"
            throw BonsAIEngineError.unavailable("OpenAI Images: \(detail)")
        }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = root["data"] as? [[String: Any]],
              let first = items.first
        else {
            throw BonsAIEngineError.unavailable("OpenAI Images: could not read the image reply.")
        }
        if let b64 = first["b64_json"] as? String,
           let jpeg = Data(base64Encoded: b64),
           !jpeg.isEmpty {
            return jpeg
        }
        if let urlString = first["url"] as? String,
           let imageURL = URL(string: urlString) {
            let (imageData, _) = try await URLSession.shared.data(from: imageURL)
            guard !imageData.isEmpty else {
                throw BonsAIEngineError.unavailable("OpenAI Images: empty image download.")
            }
            return imageData
        }
        throw BonsAIEngineError.unavailable("OpenAI Images: no image in the reply.")
    }

    private static func errorDetail(from data: Data) -> String? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return String(data: data, encoding: .utf8)
        }
        if let error = root["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        return root["message"] as? String
    }
}

enum BonsAIImageGenerationCopy {
    static let needOpenAIKey =
        "To generate images, BonsAI needs the OpenAI key (not Claude). In Add-on, choose OpenAI, paste the OpenAI key, then ask again with a word like “generer bilde”. Claude stays for chat."

    static let successCaption =
        "Here is the generated image (OpenAI)."
}
