//
//  MobileGettingStartedView.swift
//  Bonsai World
//
//  Settings → Getting Started — same collapsed sections as Mac, wording for the phone.
//

import SwiftUI

struct MobileGettingStartedView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                intro

                VStack(spacing: FaloSpacing.small) {
                    collapseBox(
                        title: "About Bonsai World",
                        excerpt: "Where it came from, what it aims to be, and an open invitation for feedback.",
                        systemImage: "leaf.circle",
                        paragraphs: [
                            "Bonsai World began as a personal tool for one grower’s collection — a quiet place to keep trees, care, photos, and plans together, without turning the craft into paperwork.",
                            "It has grown slowly, with the benches and the trees as the teacher. When something was missing in real work — a clearer overview, a better place for yamadori, a safer library — that became the next piece of the app.",
                            "The aim is usefulness you barely notice: see what you have, where each tree lives, what needs attention, and what you have already done. Mac and iPhone share the same library idea: each device keeps a full local copy; iCloud carries the changes between them when you are signed in.",
                            "The program is still growing. Rough edges and mistakes are expected. Suggestions, corrections, and reports of what does not work are welcome and gratefully received — they shape what comes next. There is no automatic error report yet; when something fails, the app shows it where you are working. A simple way to send feedback from inside the app may come later.",
                            "Thank you for using Bonsai World, and for any patience and insight you bring while it matures."
                        ]
                    )

                    collapseBox(
                        title: "What Bonsai World is",
                        excerpt: "Your home for the trees you care for — Home first, then the field.",
                        systemImage: "square.grid.2x2",
                        paragraphs: [
                            "Bonsai World is your home for the trees you care for. It helps you see what you have, where each tree lives, what needs attention, and what you have already done — without turning care into paperwork.",
                            "On iPhone, Home is the starting point: Attention and Tasks, then Field worlds (Trees, Yamadori, Seeds, and the rest), Knowledge, and Places."
                        ]
                    )

                    collapseBox(
                        title: "Home",
                        excerpt: "A quiet overview of attention, shaping, and Tasks.",
                        systemImage: "house",
                        paragraphs: [
                            "Open Home when you want a quiet overview of the collection. You will see which trees need attention, shaping still in progress, and a summary of Tasks.",
                            "Use it as a starting point: glance at what needs attention, then open Tasks or a tree when something stands out."
                        ]
                    )

                    collapseBox(
                        title: "Tasks",
                        excerpt: "Your work list — overdue, today, and later.",
                        systemImage: "checklist",
                        paragraphs: [
                            "Tasks is your work list over time. Open the Tasks tab for overdue and today, then browse what falls later.",
                            "Open a task to read the details, mark it done, or postpone if needed. Tasks stay linked to the trees and care work they belong to."
                        ]
                    )

                    collapseBox(
                        title: "Garden",
                        excerpt: "Trees, collections, and locations — day to day.",
                        systemImage: "tree",
                        paragraphs: [
                            "Garden is where your living collection lives day to day.",
                            "My Trees holds the trees you care for. Open a tree to see Overview — Design & development, Care & next step, and Tree story — then edit details, add photos, assign a pot, and follow its timeline of work and notes.",
                            "Collections let you group trees the way you think about them — for example by style, bench, or a project. Locations and Gardens map where trees and spots actually stand."
                        ]
                    )

                    collapseBox(
                        title: "Care",
                        excerpt: "Placement, schedules, and work on each tree.",
                        systemImage: "drop",
                        paragraphs: [
                            "Care guidance lives in Knowledge and on each tree. Schedules and Tasks keep watering, fertilizing, and other routines on track.",
                            "On each tree, Placement and Location say where it stands. Work history records what you have already done."
                        ]
                    )

                    collapseBox(
                        title: "Nursery",
                        excerpt: "Seeds, cuttings, and air layers before My Trees.",
                        systemImage: "leaf",
                        paragraphs: [
                            "Nursery is for material that is not yet a finished tree in your collection.",
                            "Seeds follows a batch from preparation and stratification through sowing and germination. Cuttings and Air Layers work the same idea for those methods. When ready, create trees so they join My Trees."
                        ]
                    )

                    collapseBox(
                        title: "Yamadori",
                        excerpt: "Trips and finds before they join My Trees.",
                        systemImage: "figure.hiking",
                        paragraphs: [
                            "Yamadori is for wild-collected material before it becomes part of My Trees.",
                            "Start a trip, record finds, add observations and photos, and mark a find as collected when you bring it home. When it is ready, move it into My Trees — until then it stays in Yamadori."
                        ]
                    )

                    collapseBox(
                        title: "Inventory",
                        excerpt: "Pots, soil, fertilizers, wire, tools, and stock.",
                        systemImage: "shippingbox",
                        paragraphs: [
                            "Inventory is your shed and cupboard: pots, soil, fertilizers, wire, tools, chemicals, and consumables.",
                            "Keep stock up to date and assign pots to trees from the tree or from Pots. Pot brands live under Settings when you need the reference list."
                        ]
                    )

                    collapseBox(
                        title: "Media",
                        excerpt: "Images and recent work across the library.",
                        systemImage: "photo.on.rectangle",
                        paragraphs: [
                            "Images browses every photo in your library. You can focus on one tree, filter Primary Images, and open a tree’s photos from the tree itself. Mark a primary photo so lists and Overview show the face you want.",
                            "Work lists recent work across trees so care history is easy to scan without opening each profile."
                        ]
                    )

                    collapseBox(
                        title: "Knowledge",
                        excerpt: "Handbook, species library, and care guides.",
                        systemImage: "book.closed",
                        paragraphs: [
                            "Knowledge is reading and reference while you work — not a separate course outside the app.",
                            "Open the Bonsai Handbook for care topics, Species Library for species profiles, and the fertilizer, soil, and seed stratification guides when you need a refresher. Sections open and close like the boxes on this page."
                        ]
                    )

                    collapseBox(
                        title: "Page help (?)",
                        excerpt: "A short explanation of the page you are on.",
                        systemImage: "questionmark.circle",
                        paragraphs: [
                            "Many hubs show a question-mark control near the title or next to New…. Tap it for a short note about that page — what it is for, and how to use it.",
                            "Page help is meant to be brief. For the full tour of the app, stay here in Getting Started."
                        ]
                    )

                    collapseBox(
                        title: "Library Management",
                        excerpt: "Profile, sync, backup, and this iPhone’s library.",
                        systemImage: "gearshape",
                        paragraphs: [
                            "Settings holds your profile name, regional preferences, notifications, and Library Management.",
                            "Each device keeps a complete library in the app’s private folder. When iCloud is available, record changes sync with Mac — iCloud is transport, not the working disk. Use Sync now when you want to fetch or push pending changes. You can also choose whether this iPhone keeps full original photos or lighter local copies.",
                            "From Library Management you can export a ZIP backup, import a package, clear photos, or reset to demo."
                        ]
                    )
                }
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("Getting Started")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("How to find your way around Bonsai World")
                .font(FaloTypography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text("Open a section below for a short guide. The first section is About the program itself.")
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func collapseBox(
        title: String,
        excerpt: String,
        systemImage: String,
        paragraphs: [String]
    ) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: FaloSpacing.small) {
                ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.top, FaloSpacing.small)
            .padding(.bottom, FaloSpacing.xSmall)
        } label: {
            HStack(alignment: .top, spacing: FaloSpacing.small) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(BonsaiWorldColors.accent)
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(BonsaiWorldColors.textPrimary)
                    Text(excerpt)
                        .font(FaloTypography.caption)
                        .foregroundStyle(BonsaiWorldColors.textSecondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(FaloSpacing.medium)
        .background(BonsaiWorldColors.raisedSurface, in: RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: FaloRadius.medium, style: .continuous)
                .strokeBorder(BonsaiWorldColors.border, lineWidth: 1)
        }
    }
}

#Preview {
    NavigationStack {
        MobileGettingStartedView()
    }
}
