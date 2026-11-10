//
//  LibraryImportPreviewSheet.swift
//  Bonsai World
//
//  Confirms Excel or ZIP import before applying changes.
//  ZIP restore: all sections checked by default; grower can uncheck.
//

import SwiftUI

struct LibraryImportPreviewSheet: View {
    let title: String
    let summary: String
    let issues: [LibraryImportIssue]
    let canImport: Bool
    var confirmTitle: String = "Import"
    /// When set (ZIP restore), shows the open-library path the user is about to replace.
    var destinationPathDisplay: String? = nil
    /// ZIP restore sections — all on by default; grower can uncheck.
    var restoreSections: [LibraryRestoreSection]? = nil
    var importAction: ([LibraryRestoreSection]) async -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isImporting = false
    @State private var selectedSections: Set<LibraryRestoreSection> = []

    init(
        title: String,
        summary: String,
        issues: [LibraryImportIssue],
        canImport: Bool,
        confirmTitle: String = "Import",
        destinationPathDisplay: String? = nil,
        restoreSections: [LibraryRestoreSection]? = nil,
        importAction: @escaping ([LibraryRestoreSection]) async -> Void
    ) {
        self.title = title
        self.summary = summary
        self.issues = issues
        self.canImport = canImport
        self.confirmTitle = confirmTitle
        self.destinationPathDisplay = destinationPathDisplay
        self.restoreSections = restoreSections
        self.importAction = importAction
        _selectedSections = State(initialValue: Set(restoreSections ?? []))
    }

    private var allSectionsSelected: Bool {
        guard let restoreSections, !restoreSections.isEmpty else { return true }
        return selectedSections.count == restoreSections.count
    }

    private var effectiveConfirmTitle: String {
        guard restoreSections != nil else { return confirmTitle }
        return allSectionsSelected ? "Replace library" : "Replace selected"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.large) {
            Text(title)
                .font(FaloTypography.headline)

            Text(summary)
                .font(FaloTypography.body)
                .foregroundStyle(.secondary)

            if let destinationPathDisplay {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text(
                        allSectionsSelected
                            ? "This will replace everything in:"
                            : "Selected areas replace matching data in:"
                    )
                    .font(FaloTypography.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                    Text(destinationPathDisplay)
                        .font(FaloTypography.body.weight(.medium))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(FaloSpacing.medium)
                        .background {
                            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                .fill(Color.primary.opacity(0.04))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
                        }
                }
            }

            if let restoreSections, !restoreSections.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.small) {
                    HStack {
                        Text("Include from backup")
                            .font(FaloTypography.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(allSectionsSelected ? "Uncheck all" : "Check all") {
                            if allSectionsSelected {
                                selectedSections.removeAll()
                            } else {
                                selectedSections = Set(restoreSections)
                            }
                        }
                        .buttonStyle(.link)
                        .disabled(isImporting)
                    }

                    ScrollView {
                        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            ForEach(restoreSections) { section in
                                Toggle(section.title, isOn: binding(for: section))
                                    .font(FaloTypography.body)
                                    .disabled(isImporting)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 260)
                }
            }

            if !issues.isEmpty {
                VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                    Text("Issues")
                        .font(FaloTypography.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    ScrollView {
                        VStack(alignment: .leading, spacing: FaloSpacing.xSmall) {
                            ForEach(issues.prefix(20)) { issue in
                                Text("\(issue.sheet) row \(issue.row): \(issue.message)")
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if issues.count > 20 {
                                Text("…and \(issues.count - 20) more.")
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 180)
                }
            }

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .disabled(isImporting)

                Spacer()

                if isImporting {
                    ProgressView()
                        .controlSize(.small)
                }

                Button(canImport ? effectiveConfirmTitle : "Close") {
                    if canImport {
                        Task {
                            isImporting = true
                            await importAction(Array(selectedSections))
                            isImporting = false
                            dismiss()
                        }
                    } else {
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(
                    isImporting
                        || (!canImport && issues.isEmpty)
                        || (restoreSections != nil && selectedSections.isEmpty)
                )
            }
        }
        .padding(FaloSpacing.xLarge)
        .frame(width: 520)
    }

    private func binding(for section: LibraryRestoreSection) -> Binding<Bool> {
        Binding(
            get: { selectedSections.contains(section) },
            set: { isOn in
                if isOn {
                    selectedSections.insert(section)
                } else {
                    selectedSections.remove(section)
                }
            }
        )
    }
}
