//
//  GettingStartedView.swift
//  Bonsai World
//
//  Settings → Getting Started — how to use Bonsai World, written for the grower.
//  Collapsed sections match Knowledge (HandbookCollapseBox). Includes About.
//

import SwiftUI

struct GettingStartedView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: FaloSpacing.large) {
                intro

                VStack(spacing: FaloSpacing.small) {
                    aboutBox
                    whatItIsBox
                    dashboardBox
                    tasksBox
                    gardenBox
                    careBox
                    nurseryBox
                    yamadoriBox
                    inventoryBox
                    mediaBox
                    knowledgeBox
                    helpBox
                    contextToolsBox
                    librarySettingsBox
                }
            }
            .padding(FaloSpacing.xLarge)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .faloScrollSurface()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .faloWorkspaceCanvas()
        .bonsaiWorkspaceNavigationTitle("Getting Started")
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            Text("How to find your way around Bonsai World")
                .font(FaloTypography.headline)
                .foregroundStyle(BonsaiWorldColors.textPrimary)
            Text("Open a section below for a short guide — what each part is for, and how to use it day to day. The first section is About the program itself.")
                .font(FaloTypography.body)
                .foregroundStyle(BonsaiWorldColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Sections

    private var aboutBox: some View {
        HandbookCollapseBox(
            title: "About Bonsai World",
            excerpt: "Where it came from, what it aims to be, and an open invitation for feedback.",
            systemImage: "leaf.circle"
        ) {
            guideParagraphs([
                "Bonsai World began as a personal tool for one grower’s collection — a quiet place to keep trees, care, photos, and plans together, without turning the craft into paperwork.",
                "It has grown slowly, with the benches and the trees as the teacher. When something was missing in real work — a clearer overview, a better place for yamadori, a safer library — that became the next piece of the app.",
                "The aim is usefulness you barely notice: see what you have, where each tree lives, what needs attention, and what you have already done. Mac and iPhone share the same library idea: each device keeps a full local copy; iCloud carries the changes between them when you are signed in.",
                "The program is still growing. Rough edges and mistakes are expected. Suggestions, corrections, and reports of what does not work are welcome and gratefully received — they shape what comes next. There is no automatic error report yet; when something fails, the app shows it where you are working. A simple way to send feedback from inside the app may come later.",
                "Thank you for using Bonsai World, and for any patience and insight you bring while it matures."
            ])
        }
    }

    private var whatItIsBox: some View {
        HandbookCollapseBox(
            title: "What Bonsai World is",
            excerpt: "Your home for the trees you care for — overview first, then today’s work.",
            systemImage: "square.grid.2x2"
        ) {
            guideParagraphs([
                "Bonsai World is your home for the trees you care for. It helps you see what you have, where each tree lives, what needs attention, and what you have already done — without turning care into paperwork.",
                "Everything starts from your trees. The left sidebar is ordered the way most growers work through a day: first an overview, then today’s work, then the garden, then care, nursery, yamadori, and the things you keep in stock."
            ])
        }
    }

    private var dashboardBox: some View {
        HandbookCollapseBox(
            title: "Dashboard",
            excerpt: "A quiet overview of the collection and what needs attention.",
            systemImage: "rectangle.3.group"
        ) {
            guideParagraphs([
                "Open Dashboard when you want a quiet overview of the collection. You will see how many trees you have, which tasks are waiting, weather notes for your garden, and reminders such as upcoming repotting.",
                "Use it as a starting point: glance at what needs attention, then jump into Tasks or a tree when something stands out."
            ])
        }
    }

    private var tasksBox: some View {
        HandbookCollapseBox(
            title: "Tasks",
            excerpt: "Your work list over time — overdue through next year.",
            systemImage: "checklist"
        ) {
            guideParagraphs([
                "Tasks is your work list over time. Choose Overdue, Today, This Week, This Month, This Year, or Next Year to see what falls in that window.",
                "Open a task to read the details, mark it done, or undo if you finished it by mistake. Tasks stay linked to the trees and care work they belong to, so the list stays meaningful instead of becoming a pile of loose notes."
            ])
        }
    }

    private var gardenBox: some View {
        HandbookCollapseBox(
            title: "Garden",
            excerpt: "Trees, collections, and locations — the living collection day to day.",
            systemImage: "tree"
        ) {
            guideParagraphs([
                "Garden is where your living collection lives day to day.",
                "Trees shows My Trees and Former Trees. Add a new tree from scratch, or duplicate an existing tree’s info when you are registering a similar one. Open a tree to see Overview — Design & development, Care & next step, and Tree story — then edit details (changes save as you go), add photos, assign a pot, and follow its timeline of work and notes. Edit → Undo can restore a deleted tree or a saved tree edit on Mac.",
                "Collections let you group trees the way you think about them — for example by style, bench, or a project you are working on. You can build a collection by hand, or use smart collections that gather trees that match rules you set.",
                "Locations is the map of your gardens and places. Put trees and spots where they actually stand so weather and placement stay connected to real ground."
            ])
        }
    }

    private var careBox: some View {
        HandbookCollapseBox(
            title: "Care",
            excerpt: "Watering, fertilizing, placement, winter and spring, and more.",
            systemImage: "drop"
        ) {
            guideParagraphs([
                "Care is guidance for keeping trees healthy. Sidebar order: Watering, Fertilizing, Placement, Winter Care, Spring Care, then Repotting, Health, and Seasonal Care. Watering, Fertilizing, Placement, Winter Care, and Spring Care include recommendation engines; the others track Tasks and Work.",
                "On each tree, Placement strategy is Always indoors, Always outdoors, or Seasonal. Always indoors stays at Home. Always outdoors stays at Home when Winter is empty, and follows Season when Winter is set. Seasonal moves Standing now between Home and Winter. Where the tree stands now is Location. Care → Placement lists gaps (missing Location, Seasonal trees on the wrong season during Winter or Spring Care). Winter Care (date or frost) and Spring Care (date only) are checklists for Seasonal trees — multi-select in Care, also in Tasks. Greenhouse, Cold Greenhouse, and Polytunnel Locations get a spring heat / vent check under Spring Care (date in Settings → Care)."
            ])
        }
    }

    private var nurseryBox: some View {
        HandbookCollapseBox(
            title: "Nursery",
            excerpt: "Seeds, cuttings, and air layers before they join My Trees.",
            systemImage: "leaf"
        ) {
            guideParagraphs([
                "Nursery is for material that is not yet a finished tree in your collection.",
                "Seeds has two views: Seed Work for the steps you take along the way, and Overview for the batch as a whole. Follow a batch from preparation and stratification through sowing and germination. When seedlings are ready, you can create trees from them so they join My Trees.",
                "Cuttings and Air Layers work the same idea for those methods: record the piece, move it through its stages, and keep progress in one place."
            ])
        }
    }

    private var yamadoriBox: some View {
        HandbookCollapseBox(
            title: "Yamadori",
            excerpt: "Trips, finds, and collected material before it joins My Trees.",
            systemImage: "figure.hiking"
        ) {
            guideParagraphs([
                "Yamadori is for wild-collected material before it becomes part of My Trees.",
                "Start a trip, record finds, add observations and photos as you learn the tree, and mark a find as collected when you bring it home. When it is ready to join the collection, move it into My Trees — until then it stays in Yamadori so collected material does not get mixed with established trees."
            ])
        }
    }

    private var inventoryBox: some View {
        HandbookCollapseBox(
            title: "Inventory",
            excerpt: "Pots, soil, fertilizers, wire, tools, and stock.",
            systemImage: "shippingbox"
        ) {
            guideParagraphs([
                "Inventory is your shed and cupboard: pots, soil, fertilizers, wire, tools, chemicals, and consumables.",
                "Keep stock up to date, assign pots to trees, run a stocktake when you want a clear count, and export a Stock Report to Excel if you need a list outside the app. Pot brands and makers live under Settings when you need the reference lists."
            ])
        }
    }

    private var mediaBox: some View {
        HandbookCollapseBox(
            title: "Media",
            excerpt: "Images, documents, and videos with your library.",
            systemImage: "photo.on.rectangle"
        ) {
            guideParagraphs([
                "Media holds the pictures of your trees and work. Under Images you can import photos, crop a presentation view without changing the original file, and rotate when needed. Mark a primary photo on a tree so lists and Overview show the face you want.",
                "Documents and Videos are there when you want to keep related files with the library. Browse Images from here, or open a tree’s photos from the tree itself."
            ])
        }
    }

    private var knowledgeBox: some View {
        HandbookCollapseBox(
            title: "Knowledge",
            excerpt: "Handbook, species library, and care guides while you work.",
            systemImage: "book.closed"
        ) {
            guideParagraphs([
                "Knowledge is reading and reference while you work — not a separate course outside the app.",
                "Open the Bonsai Handbook for care topics, Species Library for species profiles, and the fertilizer, soil, and seed stratification guides when you need a refresher. Sections open and close like the boxes on this page. Use Knowledge when a tree or nursery step raises a question."
            ])
        }
    }

    private var helpBox: some View {
        HandbookCollapseBox(
            title: "Page help (?)",
            excerpt: "A short explanation of the page you are on.",
            systemImage: "questionmark.circle"
        ) {
            guideParagraphs([
                "Many workspace pages show a question-mark control near the title or next to New…. Tap it for a short note about that page — what it is for, and where related tools live.",
                "Page help is meant to be brief. For the full tour of the app, stay here in Getting Started."
            ])
        }
    }

    private var contextToolsBox: some View {
        HandbookCollapseBox(
            title: "Context Tools",
            excerpt: "Actions for the area you are in right now (Mac).",
            systemImage: "wrench.and.screwdriver"
        ) {
            guideParagraphs([
                "At the bottom of the left sidebar you will always find Context Tools. This is the place to do something in the area you are in right now.",
                "The tools change as you move — for example Tree Tools when you are in Garden → Trees. Look here first when you want to add a tree, import photos, or take the next step for the page you have open. On iPhone, the same kinds of actions live in the page’s own buttons and menus."
            ])
        }
    }

    private var librarySettingsBox: some View {
        HandbookCollapseBox(
            title: "Library & Settings",
            excerpt: "Profile, sync, backup, and how your data lives on this Mac.",
            systemImage: "gearshape"
        ) {
            guideParagraphs([
                "Settings is for you and your library: profile name and gardens, regional preferences, appearance, notifications, and reference lists such as pot brands.",
                "Each device keeps a complete library in the app’s private folder. When iCloud is available, record changes sync between Mac and iPhone — iCloud is transport, not the working disk. Use Sync now in Library Management when you want to fetch or push pending changes.",
                "Library Management is where your data lives on this Mac. From here you can see the library folder, make a backup ZIP, restore from a backup, or switch to another library. Keep backup and restore here so everyday care stays in the workspace, not buried in file menus."
            ])
        }
    }

    private func guideParagraphs(_ paragraphs: [String]) -> some View {
        VStack(alignment: .leading, spacing: FaloSpacing.small) {
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(FaloTypography.body)
                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    GettingStartedView()
}
