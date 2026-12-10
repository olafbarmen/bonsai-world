//
//  MobileFeedbackView.swift
//  Bonsai World
//
//  My World → Send feedback. Opens system Mail (placeholder address).
//

import SwiftUI

struct MobileFeedbackView: View {
    @Environment(\.openURL) private var openURL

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
            .listRowBackground(BonsaiWorldColors.surface)

            Section {
                TextEditor(text: $message)
                    .font(FaloTypography.body)
                    .frame(minHeight: 140)
                    .accessibilityLabel("Feedback message")
            } header: {
                Text("Your message")
                    .font(FaloTypography.sectionHeading)
                    .foregroundStyle(BonsaiWorldColors.textPrimary)
                    .textCase(nil)
            }
            .listRowBackground(BonsaiWorldColors.surface)

            Section {
                Button("Open Mail…") {
                    openMail()
                }
                .disabled(!canSend)
                .foregroundStyle(canSend ? BonsaiWorldColors.accent : BonsaiWorldColors.textSecondary)

                if let mailError {
                    Text(mailError)
                        .font(FaloTypography.caption)
                        .foregroundStyle(.red)
                }
            } footer: {
                Text("Opens Mail addressed to \(BonsaiFeedbackMail.placeholderAddress) (temporary — change later when a dedicated inbox is ready).")
                    .font(FaloTypography.caption)
            }
            .listRowBackground(BonsaiWorldColors.surface)
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Send feedback")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func openMail() {
        mailError = nil
        guard let url = BonsaiFeedbackMail.mailtoURL(
            message: message,
            platformLabel: "iPhone"
        ) else {
            mailError = "Could not prepare the Mail message."
            return
        }
        openURL(url)
    }
}

#Preview {
    NavigationStack {
        MobileFeedbackView()
    }
}
