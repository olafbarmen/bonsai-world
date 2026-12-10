//
//  FeedbackSettingsView.swift
//  Bonsai World
//
//  My World → Send feedback. Opens system Mail (placeholder address).
//

import AppKit
import SwiftUI

struct FeedbackSettingsView: View {
    @State private var message = ""
    @State private var mailError: String?

    private var canSend: Bool {
        !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                Text(
                    "Use this form to report suggestions, corrections, or problems with Bonsai World."
                )
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

                Text(
                    "This channel is not a live chat and does not provide guaranteed response times. Your message is delivered by email to the developer of Bonsai World. You will receive a reply by email when a response is warranted — typically for a confirmed issue, a clarification, or a proposal that informs future work."
                )
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

                Text(
                    "Please provide sufficient detail for investigation (what you were doing, what you expected, and what occurred). Attachments such as screenshots may be added in Mail before sending."
                )
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            Section {
                TextEditor(text: $message)
                    .font(FaloTypography.body)
                    .frame(minHeight: 160)
                    .accessibilityLabel("Feedback message")
            } header: {
                Text("Your message")
            }

            Section {
                Button("Open Mail…") {
                    openMail()
                }
                .disabled(!canSend)

                if let mailError {
                    Text(mailError)
                        .font(FaloTypography.caption)
                        .foregroundStyle(.red)
                }
            } footer: {
                Text("Opens Mail addressed to \(BonsaiFeedbackMail.placeholderAddress) (temporary — change later when a dedicated inbox is ready).")
                    .font(FaloTypography.caption)
            }
        }
        .formStyle(.grouped)
        .faloScrollSurface()
        .bonsaiWorkspaceNavigationTitle("Send feedback")
    }

    private func openMail() {
        mailError = nil
        guard let url = BonsaiFeedbackMail.mailtoURL(
            message: message,
            platformLabel: "Mac"
        ) else {
            mailError = "Could not prepare the Mail message."
            return
        }
        let opened = NSWorkspace.shared.open(url)
        if !opened {
            mailError = "Mail could not be opened. Check that a mail account is set up on this Mac."
        }
    }
}

#Preview {
    FeedbackSettingsView()
}
