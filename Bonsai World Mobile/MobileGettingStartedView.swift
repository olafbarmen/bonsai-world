//
//  MobileGettingStartedView.swift
//  Bonsai World
//
//  Settings → Welcome to Bonsai World — same themes as Mac, wording for the phone.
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
                            "On iPhone, Home is the starting point: Attention and Tasks, then Field worlds (Trees, Yamadori, Seeds, Inventory, Economy, and the rest), Knowledge, and Places."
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
                        title: "Search",
                        excerpt: "Find trees, inventory, Work, Knowledge, and Places.",
                        systemImage: "magnifyingglass",
                        paragraphs: [
                            "Search is on the bottom menu (magnifying glass), between Tasks and More. It finds the same kinds of things as Search on Mac: trees, gardens, collections, pots, yamadori, seeds, Projects, Propagation, Work, inventory, soil, tasks, images, Handbook, Species Library, and Places.",
                            "You can also open Search from My World → Search. Tap a result to go there."
                        ]
                    )

                    collapseBox(
                        title: "Alerts",
                        excerpt: "What needs attention now — not your Task list.",
                        systemImage: "exclamationmark.circle",
                        paragraphs: [
                            "Alerts live on Home. They show what needs attention right now: overdue care, health, weather risks, and seasonal reminders for the trees you have — matched to species groups and the Care Calendar phase.",
                            "Alerts are not Tasks. Open an alert to go to Care, Handbook, or a matching tree. You can dismiss a seasonal alert for this season; it returns automatically next year.",
                            "To change what appears: My World → Preferences → Seasonal alerts turns each seasonal row on or off and lets you Add your own. My World → Preferences → Notifications controls which care, weather, and seasonal alerts show in the app."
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
                        excerpt: "Trees, collections, gardens, and locations.",
                        systemImage: "tree",
                        paragraphs: [
                            "Garden is where your living collection lives day to day.",
                            "My Trees holds the trees you care for. Open a tree to see Overview — Design & development, Care & next step, and Tree story — then edit details, add photos, assign a pot, and follow its timeline of work and notes.",
                            "Collections let you group trees the way you think about them — for example by style, bench, or a project.",
                            "Gardens are the named places you grow — a home garden, a mountain plot, a club space. Each garden can have its own climate notes and care timing.",
                            "Locations are the spots inside a garden (or elsewhere) where a tree actually stands — a bench, a greenhouse, a winter shelf. Put trees on real Locations so placement and care stay connected to the ground."
                        ]
                    )

                    collapseBox(
                        title: "Shaping",
                        excerpt: "Design intent and work in progress on each tree.",
                        systemImage: "pencil.and.outline",
                        paragraphs: [
                            "Shaping is where design lives — the plan for a tree’s form, and the work still in progress.",
                            "Open a tree and use its Shaping view to record what you intend and what is underway. Home also surfaces trees with shaping in progress so you can jump straight back into that work."
                        ]
                    )

                    collapseBox(
                        title: "Care",
                        excerpt: "Placement, schedules, and work on each tree.",
                        systemImage: "drop",
                        paragraphs: [
                            "Open Care from More on the bottom menu. Care guidance also lives in Knowledge and on each tree. Schedules and Tasks keep watering, fertilizing, and other routines on track.",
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
                        title: "Economy",
                        excerpt: "Purchase, current value, sales, and ledger for the collection.",
                        systemImage: "sterlingsign.circle",
                        paragraphs: [
                            "Economy is where money and value for the collection come together — not a bank, but a clear view of what you have spent, what you hold, and what has come back in.",
                            "Open Economy from Home for Trees in care, Pots, and Inventory (purchase and current totals), Sold trees, other assets, education, and services, plus Money spent, Holdings, and Income at the bottom.",
                            "Purchase and current amounts on trees and pots feed this overview. Currency lives in Settings."
                        ]
                    )

                    collapseBox(
                        title: "Media",
                        excerpt: "Images — and Documents and Videos on Mac.",
                        systemImage: "photo.on.rectangle",
                        paragraphs: [
                            "Media keeps the files that belong with your library — not only pictures.",
                            "On iPhone, Images browses every photo. You can focus on one tree, filter Primary Images, and open a tree’s photos from the tree itself. Mark a primary photo so lists and Overview show the face you want.",
                            "On Mac, Media also holds Documents (PDFs and related files) and Videos next to the same library."
                        ]
                    )

                    collapseBox(
                        title: "Work",
                        excerpt: "What you have already done — history across trees.",
                        systemImage: "wrench.and.screwdriver",
                        paragraphs: [
                            "Work is the record of care and techniques you have already carried out — linked to the trees they belong to.",
                            "Open Work when you want to scan recent activity across the collection without opening each tree. Completing a Task often creates Work so plans and deeds stay connected. Each tree also shows its own work history."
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
                            "Page help is meant to be brief. For the full tour of the app, stay here in Welcome to Bonsai World."
                        ]
                    )

                    collapseBox(
                        title: "Context Tools",
                        excerpt: "Mac action strip — on iPhone the actions live on each page.",
                        systemImage: "sidebar.squares.leading",
                        paragraphs: [
                            "On Mac, Context Tools sits at the bottom of the left sidebar. It changes with the page — add, import, delete, and other actions for what you are looking at right now. Search also lives there on Mac.",
                            "iPhone has no Context Tools strip. Day-to-day actions live in each page’s own buttons and menus. For finding something across the library, use the Search tab (magnifying glass) on the bottom menu."
                        ]
                    )

                    collapseBox(
                        title: "My World",
                        excerpt: "Personal, preferences, catalog lists, and library storage.",
                        systemImage: "globe",
                        paragraphs: [
                            "My World is the place for you and the library around the trees. Personal holds Search, Welcome, and your profile. Appearance and Preferences cover look, region, notifications, and care dates. Catalog holds reference lists such as pot brands. Library is only Library Management — storage, sync, and backup.",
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
        .navigationTitle("Welcome to Bonsai World")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("How to find your way around Bonsai World")
                .font(FaloTypography.headline)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text("Open a section below for a short guide. The first section is About the program itself.")
                .font(FaloTypography.body)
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
                        .font(FaloTypography.body)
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
