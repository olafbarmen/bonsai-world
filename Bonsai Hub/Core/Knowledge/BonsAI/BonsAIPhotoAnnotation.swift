//
//  BonsAIPhotoAnnotation.swift
//  Bonsai World
//
//  Marks drawn on the grower’s photo (cut / wire / focus) — not a new generated image.
//

import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct BonsAIPhotoMark: Hashable, Sendable {
    enum Kind: String, Hashable, Sendable {
        case circle
        case arrow
        case label
    }

    var kind: Kind
    /// Normalized 0…1, top-left origin.
    var x: Double
    var y: Double
    var x2: Double?
    var y2: Double?
    var label: String
}

struct BonsAIReply: Sendable {
    var text: String
    var annotatedJPEG: Data?
    /// Show Open Add-on under this reply (e.g. need OpenAI for image generation).
    var showsOpenAddOn: Bool = false
}

/// Prior chat turns so BonsAI answers follow-ups in context.
struct BonsAITurn: Sendable, Equatable {
    enum Role: Sendable {
        case grower
        case bonsai
    }

    var role: Role
    var text: String
}

enum BonsAIPhotoAnnotationParsing {
    /// Line the model appends so we can strip it from chat text.
    static let marksPrefix = "MARKS_JSON:"

    static func marks(from text: String) -> [BonsAIPhotoMark] {
        guard let data = jsonData(in: text) else { return [] }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawMarks = root["marks"] as? [[String: Any]]
        else { return [] }

        return rawMarks.compactMap { raw in
            let kindRaw = (raw["kind"] as? String)?.lowercased() ?? "circle"
            let kind: BonsAIPhotoMark.Kind
            switch kindRaw {
            case "arrow": kind = .arrow
            case "label": kind = .label
            default: kind = .circle
            }
            guard let x = number(raw["x"]), let y = number(raw["y"]) else { return nil }
            let label = (raw["label"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return BonsAIPhotoMark(
                kind: kind,
                x: clamp01(x),
                y: clamp01(y),
                x2: number(raw["x2"]).map(clamp01),
                y2: number(raw["y2"]).map(clamp01),
                label: String(label.prefix(40))
            )
        }
    }

    /// True when the model mentioned MARKS_JSON (even with broken formatting).
    static func mentionsMarksJSON(_ text: String) -> Bool {
        text.range(of: "MARKS_JSON", options: .caseInsensitive) != nil
    }

    /// Removes MARKS_JSON block (and broken variants like "(MARKS_JSON):") from the visible reply.
    static func strippingMarksJSON(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let range = trimmed.range(of: "MARKS_JSON", options: .caseInsensitive) else {
            return trimmed
        }
        var start = range.lowerBound
        // Include a leading "(" or intro clause on the same line.
        if start > trimmed.startIndex {
            let before = trimmed[..<start]
            if let lineStart = before.lastIndex(of: "\n") {
                let sameLine = trimmed[trimmed.index(after: lineStart)..<start]
                if sameLine.count < 80 {
                    start = trimmed.index(after: lineStart)
                }
            } else if before.count < 80 {
                start = trimmed.startIndex
            }
            while start > trimmed.startIndex {
                let prev = trimmed.index(before: start)
                if trimmed[prev] == "(" || trimmed[prev].isWhitespace {
                    start = prev
                } else {
                    break
                }
            }
        }
        return trimmed[..<start]
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Grower asks for a new / edited image (OpenAI Images) — not circle/arrow marks.
    static func wantsImageGeneration(prompt: String) -> Bool {
        let q = prompt.lowercased()
        let keys = [
            "generer", "generere", "generate", "generert",
            "lag bilde", "lag et bilde", "lag meg et bilde", "nytt bilde", "ferdig bilde",
            "skap bilde", "skap et bilde", "bildegener", "generer bilde", "generere bilde",
            "create image", "make an image", "make a picture", "generate an image",
            "generate image", "generate a picture", "draw me", "tegnet bilde",
            "edit the photo", "edit this photo", "rediger bilde",
            "redigere bilde", "edited image", "edited photo"
        ]
        return keys.contains { q.contains($0) }
    }

    /// Photo + illustrate / mark phrasing → draw marks on the grower's photo.
    static func wantsMarkup(prompt: String, priorGrowerTexts: [String] = []) -> Bool {
        if wantsMarkupSingle(prompt) { return true }
        let q = prompt.lowercased()
        let aboutImage = ["bilde", "bildet", "image", "picture", "markering", "tegn", "visuell"]
            .contains { q.contains($0) }
        guard aboutImage else { return false }
        return priorGrowerTexts.suffix(4).contains { wantsMarkupSingle($0) }
    }

    private static func wantsMarkupSingle(_ prompt: String) -> Bool {
        if wantsImageGeneration(prompt: prompt) { return false }
        let q = prompt.lowercased()
        if q.isEmpty { return true }
        let keys = [
            // Common misspelling: ilustrer (one L)
            "illustrer", "illustrere", "ilustrer", "ilustrere", "illustrate",
            "vis med", "vise med", "vis på", "vise på", "vis meg", "vise meg",
            "vise det", "vis det", "vis hvordan", "vise hvordan",
            "ved bilde", "med bilde", "med et bilde", "på bilde", "på bildet", "i bilde", "i bildet",
            "show with", "show me", "show it", "show that", "with a picture", "with an image",
            "draw on", "tegn", "tegne", "tegning",
            "annotate", "marker", "merk på", "merker", "on the photo",
            "forbedre", "improve", "retning", "direction", "klipp", "wire", "beskjær",
            "markup", "overlay", "pek ut", "pek på", "visuell", "visuelt"
        ]
        if keys.contains(where: { q.contains($0) }) { return true }
        // “vis … bilde” / “show … photo” without an exact phrase match
        let asksShow = q.contains("vis") || q.contains("show") || q.contains("tegn")
        let mentionsPhoto = q.contains("bilde") || q.contains("photo") || q.contains("picture") || q.contains("image")
        return asksShow && mentionsPhoto
    }

    /// Recent dialog turns as prompt context (text only).
    static func conversationBlock(priorTurns: [BonsAITurn], limit: Int = 12) -> String {
        let turns = Array(priorTurns.suffix(limit)).filter {
            !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        guard !turns.isEmpty else { return "" }
        var lines = [
            "Earlier in this dialog — answer the latest grower message in light of this. Do not restart with generic care tips unless they asked for that:"
        ]
        for turn in turns {
            let who = turn.role == .grower ? "Grower" : "BonsAI"
            let cleaned = strippingMarksJSON(from: turn.text)
            let clipped = String(cleaned.prefix(900))
            lines.append("\(who): \(clipped)")
        }
        return lines.joined(separator: "\n")
    }

    static let marksOnlyInstruction = """
        Mark places on this bonsai photo. Reply with ONLY this JSON (no other text):
        {"marks":[{"kind":"circle","x":0.5,"y":0.35,"label":"top"},{"kind":"circle","x":0.4,"y":0.55,"label":"branch"},{"kind":"arrow","x":0.35,"y":0.7,"x2":0.5,"y2":0.55,"label":"open"}]}
        x,y from top-left 0…1. Use 2–5 marks. Labels max 4 words.
        """

    private static func jsonData(in text: String) -> Data? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let marked = trimmed.range(of: "MARKS_JSON", options: .caseInsensitive) {
            var after = trimmed[marked.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
            // Drop optional ") :" / ":" noise after the token.
            while after.first == ")" || after.first == ":" || after.first?.isWhitespace == true {
                after = after.dropFirst().trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if let data = extractJSONObject(from: String(after)) { return data }
        }
        if let data = extractJSONObject(from: trimmed) { return data }
        return nil
    }

    private static func extractJSONObject(from text: String) -> Data? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = trimmed.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) is [String: Any] {
            return data
        }
        if let start = trimmed.range(of: "```") {
            var rest = trimmed[start.upperBound...]
            if rest.lowercased().hasPrefix("json") {
                rest = rest.dropFirst(4)
            }
            if let end = rest.range(of: "```") {
                let inner = String(rest[..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                if let data = inner.data(using: .utf8) { return data }
            }
        }
        if let start = trimmed.firstIndex(of: "{"),
           let end = trimmed.lastIndex(of: "}"),
           start < end {
            return String(trimmed[start...end]).data(using: .utf8)
        }
        return nil
    }

    private static func number(_ value: Any?) -> Double? {
        if let d = value as? Double { return d }
        if let i = value as? Int { return Double(i) }
        if let n = value as? NSNumber { return n.doubleValue }
        if let s = value as? String {
            return Double(s.replacingOccurrences(of: ",", with: "."))
        }
        return nil
    }

    private static func clamp01(_ value: Double) -> Double {
        min(1, max(0, value))
    }
}

enum BonsAIPhotoAnnotator {
    /// Draws marks on the JPEG. Works on Mac and iPhone (Core Graphics).
    static func annotate(jpeg: Data, marks: [BonsAIPhotoMark]) -> Data? {
        guard !marks.isEmpty else { return nil }
        guard let source = BonsAIImageCodec.cgImage(from: jpeg) else { return nil }

        let width = source.width
        let height = source.height
        guard width > 0, height > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }

        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        ctx.interpolationQuality = .high
        ctx.draw(source, in: bounds)

        let w = CGFloat(width)
        let h = CGFloat(height)
        let stroke = max(2.5, min(w, h) / 160)
        let accent = CGColor(srgbRed: 0.12, green: 0.62, blue: 0.38, alpha: 1)
        let outline = CGColor(gray: 1, alpha: 1)

        for mark in marks {
            let px = CGFloat(mark.x) * w
            // Source coords are top-left; CGContext is bottom-left.
            let py = h - CGFloat(mark.y) * h
            switch mark.kind {
            case .circle:
                let r = min(w, h) * 0.05
                let rect = CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)
                strokeOval(ctx, rect: rect, stroke: stroke, fill: accent, outline: outline)
            case .arrow:
                let x2 = CGFloat(mark.x2 ?? min(1, mark.x + 0.14)) * w
                let y2 = h - CGFloat(mark.y2 ?? mark.y) * h
                drawArrow(
                    ctx,
                    from: CGPoint(x: px, y: py),
                    to: CGPoint(x: x2, y: y2),
                    stroke: stroke,
                    fill: accent,
                    outline: outline
                )
            case .label:
                break
            }
            if !mark.label.isEmpty {
                drawLabel(
                    ctx,
                    mark.label,
                    at: CGPoint(x: px, y: min(h - 8, py + min(w, h) * 0.06)),
                    fontSize: max(13, min(w, h) / 26)
                )
            }
        }

        guard let annotated = ctx.makeImage() else { return nil }
        return jpegData(from: annotated, quality: 0.88)
    }

    private static func strokeOval(
        _ ctx: CGContext,
        rect: CGRect,
        stroke: CGFloat,
        fill: CGColor,
        outline: CGColor
    ) {
        ctx.setStrokeColor(outline)
        ctx.setLineWidth(stroke + 2.5)
        ctx.strokeEllipse(in: rect)
        ctx.setStrokeColor(fill)
        ctx.setLineWidth(stroke)
        ctx.strokeEllipse(in: rect)
    }

    private static func drawArrow(
        _ ctx: CGContext,
        from: CGPoint,
        to: CGPoint,
        stroke: CGFloat,
        fill: CGColor,
        outline: CGColor
    ) {
        ctx.setLineCap(.round)
        ctx.setStrokeColor(outline)
        ctx.setLineWidth(stroke + 2.5)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()

        ctx.setStrokeColor(fill)
        ctx.setLineWidth(stroke)
        ctx.move(to: from)
        ctx.addLine(to: to)
        ctx.strokePath()

        let angle = atan2(to.y - from.y, to.x - from.x)
        let head = stroke * 5
        let tip = CGMutablePath()
        tip.move(to: to)
        tip.addLine(to: CGPoint(
            x: to.x - head * cos(angle - .pi / 6),
            y: to.y - head * sin(angle - .pi / 6)
        ))
        tip.addLine(to: CGPoint(
            x: to.x - head * cos(angle + .pi / 6),
            y: to.y - head * sin(angle + .pi / 6)
        ))
        tip.closeSubpath()
        ctx.setFillColor(fill)
        ctx.addPath(tip)
        ctx.fillPath()
    }

    private static func drawLabel(_ ctx: CGContext, _ text: String, at point: CGPoint, fontSize: CGFloat) {
        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
        let textColor = CGColor(srgbRed: 0.05, green: 0.28, blue: 0.16, alpha: 1)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: textColor
        ]
        let attributed = CFAttributedStringCreate(
            nil,
            text as CFString,
            attrs as CFDictionary
        )!
        let line = CTLineCreateWithAttributedString(attributed)
        let bounds = CTLineGetBoundsWithOptions(line, [])
        let pad: CGFloat = 6
        let box = CGRect(
            x: point.x - pad,
            y: point.y - pad,
            width: ceil(bounds.width) + pad * 2,
            height: ceil(bounds.height) + pad * 2
        )
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.9))
        let rounded = CGPath(
            roundedRect: box,
            cornerWidth: 4,
            cornerHeight: 4,
            transform: nil
        )
        ctx.addPath(rounded)
        ctx.fillPath()

        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.translateBy(x: point.x, y: point.y)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func jpegData(from image: CGImage, quality: CGFloat) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else { return nil }
        CGImageDestinationAddImage(destination, image, [
            kCGImageDestinationLossyCompressionQuality: quality
        ] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
