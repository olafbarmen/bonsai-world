//
//  BonsaiFeedbackMail.swift
//  Bonsai World
//
//  Shared mailto helpers for Send feedback (Mac + iPhone).
//

import Foundation

enum BonsaiFeedbackMail {
    /// Temporary inbox until a dedicated address is configured.
    static let placeholderAddress = "olaf.barmen@gmail.com"

    static let mailSubject = "Bonsai World feedback"

    static func mailtoURL(message: String, platformLabel: String) -> URL? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        let body = """
        \(trimmed)

        —
        Bonsai World \(version) (\(build)) · \(platformLabel)
        """

        var components = URLComponents()
        components.scheme = "mailto"
        components.path = placeholderAddress
        components.queryItems = [
            URLQueryItem(name: "subject", value: mailSubject),
            URLQueryItem(name: "body", value: body),
        ]
        return components.url
    }
}
