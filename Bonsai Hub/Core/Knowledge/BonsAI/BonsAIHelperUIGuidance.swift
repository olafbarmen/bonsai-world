//
//  BonsAIHelperUIGuidance.swift
//  Bonsai World
//
//  Page + Context Tools facts for the helper popover / mobile sheet.
//  Covers both app how-to and grower questions about the page / tree.
//

import Foundation

enum BonsAIHelperUIGuidance {
    /// Mac helper: live Context Tools titles + dual-mode answer rules.
    static func promptPrefix(pageTitle: String, contextToolTitles: [String]) -> String {
        var lines = [
            "The grower is on the \(pageTitle) page in Bonsai World.",
            "You answer two kinds of questions:",
            "1) App how-to (how to add/edit/delete/find a button): exact UI steps. On Mac, those actions live in Context Tools at the bottom of the left sidebar — use those button names. Match create actions: new tree → Add Tree (Blank Tree); new collection → Add Collection; new pot → Add Pot. Never confuse Add Tree with Add to Favorite Trees (Favorite only stars an existing tree).",
            "2) Growing, design, care, next steps, or anything about the tree or content on this page: answer as an experienced grower. Use the tree facts in your instructions when a tree is selected. Do not refuse, and do not say you only help with app tools.",
            "If Garden sensors now is listed, use those live Location readings for greenhouse / drivhus temperature. Do not use outdoor Weather as greenhouse temperature.",
            "For app how-to, follow the Bonsai World map below. Do not invent menus, pages, or button names.",
            "Stay on what they asked. Keep the answer short (a few sentences).",
            "",
            Self.appMap
        ]
        if contextToolTitles.isEmpty {
            lines.append("Context Tools on this page right now (for how-to): Search only (plus whatever is already on the page).")
        } else {
            lines.append("Context Tools available right now (for how-to): \(contextToolTitles.joined(separator: "; ")).")
        }
        return lines.joined(separator: "\n")
    }

    /// iPhone helper: dual-mode; no Context Tools strip.
    static func promptPrefixMobile(pageTitle: String) -> String {
        var lines = [
            "The grower is on the \(pageTitle) page in Bonsai World on iPhone.",
            "You answer two kinds of questions:",
            "1) App how-to: exact UI steps on this screen. iPhone has no Context Tools sidebar — actions are on the page or under More / My World. Prefer the same action names as Mac when they exist.",
            "2) Growing, design, care, next steps, or anything about the tree or content on this page: answer as an experienced grower. Do not refuse, and do not say you only help with app tools.",
            "If Garden sensors now is listed, use those live Location readings for greenhouse / drivhus temperature. Do not use outdoor Weather as greenhouse temperature.",
            "For app how-to, follow the Bonsai World map below. Do not invent menus. iPhone has no Context Tools sidebar.",
            "Stay on what they asked. Keep the answer short (a few sentences).",
            "",
            Self.appMap
        ]
        if let hints = mobileHints(for: pageTitle), !hints.isEmpty {
            lines.append("Useful facts for this page (for how-to): \(hints.joined(separator: "; ")).")
        }
        return lines.joined(separator: "\n")
    }

    /// Mac-aligned names for the few mobile helper page titles.
    private static func mobileHints(for pageTitle: String) -> [String]? {
        switch pageTitle {
        case "Home":
            return [
                "Weather / forecast is already on this Home screen under the greeting",
                "Garden sensors appear on Home above Care Calendar when configured",
                "Bottom tabs are Home, BonsAI, Tasks, Search, More. Trees is on Home and under More"
            ]
        case "Trees":
            return ["Add Tree", "Open a tree for Edit and work"]
        case "Tasks":
            return ["New Task", "Complete", "Open the tree"]
        case "Search":
            return ["Search the library"]
        case "More":
            return [
                "Trees, Care, and My World",
                "Collections, Yamadori, Inventory, Knowledge, and full BonsAI are Home doorways, not More",
                "Weather is on the Home tab under the greeting"
            ]
        default:
            return nil
        }
    }

    /// Shipped Mac + iPhone places. One text so helper and full BonsAI stay aligned.
    static let appMap = """
    Bonsai World map — use only these places. Mac names are the source of truth. If a Mac Context Tools list is included with the question, those button titles are the actions on the current page (Add Tree is Blank Tree, not Favorite).

    Mac sidebar, top to bottom:
    Workspace: Dashboard, Tasks, Garden, Shaping, Care, Nursery, Yamadori, Projects, Inventory, Economy.
    Library: Media, Knowledge.
    Under the list: Context Tools (page actions — Search plus creates and edits for the open page). Below that: My World. Below that: the grower name and garden.

    Dashboard cards: Alerts, Tasks, Care Calendar, trees that need attention, Inventory alerts, Weather, Library, Garden sensors (only when Telldus Live or RainPoint Home is set up), Shaping in progress, Recent activity, Collections. Weather is this card. It needs a Garden position. It is not under More, Knowledge, or My World. Live Garden sensors (by Location) are attached to the question when present — use those for greenhouse / drivhus temperature, not Weather.

    Tasks is one sidebar row. Horizons are on that page: Overdue, Today, This Week, This Month, This Year, Next Year.

    Garden rows: Trees, Collections, Locations, Greenhouses, Gardens. Map is inside Locations, not its own sidebar row. A tree opens Overview or Shaping. Edit holds growing, work, and photos. Add Work and Add Journal are tree actions. Add Tree creates a tree. Add to Favorite Trees only stars a tree that already exists.

    Shaping in the sidebar is the shaping list. On a tree, Shaping is the segment next to Overview.

    Care is one sidebar row. Pages inside it include Watering, Fertilizing, Placement, Winter Care, Spring Care, Repotting, Health, and Seasonal Care. Tasks → Today is the day list, not a second Care list.

    Nursery rows: Seeds, Cuttings, Air Layers.
    Yamadori is its own sidebar row (trips and finds).
    Projects is its own sidebar row.

    Inventory rows: Pots, Tables, Soil, Fertilizers, Wire, Tools, Chemicals, Consumables, Stock Report. Soil Mixes and Soil Components are not sidebar rows; Search can open Soil Mixes. Tables are on Mac.

    Economy is one sidebar row (overview). Purchases, sales, and value reports are not separate sidebar rows.

    Media rows: Images, Image Collection, Videos, Documents. Notes and Audio are not sidebar rows. Notes live on each tree.

    Knowledge rows: BonsAI, Bonsai Handbook, Care Calendar, Species Library, Fertilizer Guides, Seed Stratification. Soil & Substrate and Pots & Containers are chapters inside Bonsai Handbook, not sidebar rows. Quick Guides, Video Tutorials, Courses, FAQ, and External Links are not in the sidebar.

    My World sections (same on Mac and iPhone):
    Personal: Welcome to Bonsai World, Mac and iPhone, Send feedback, User Profile.
    Appearance: Appearance.
    Preferences: Regional Settings, Notifications, Care, Seasonal alerts.
    Catalog: Reference Data (includes Soil Mixes and Locations), Pot Brands & Makers, Seed Stratification, API Add-on.
    Library: Library Management (export and import). The live library stays in the app’s private folder.
    System: version.
    API Add-on holds BonsAI keys (Claude or OpenAI) and Other APIs (Telldus Live, RainPoint Home). Add add-on stays on Other APIs so another garden API can be added. Each add-on has its own keys: Telldus four keys, RainPoint email, password, and country code (same as RainPoint Home). Keys stay on this device. Garden sensors on Dashboard / Home need keys and a Location on each sensor.

    iPhone bottom tabs: Home, BonsAI (Ask helper), Tasks, Search, More. There is no Context Tools sidebar. Creates are buttons on the page or the Home shortcuts. Trees is on Home and under More.

    Home, top to bottom: greeting, then Weather (needs Garden position in My World — not under More), then counts (My Trees, Pots, Yamadori trees), Today, Attention (Attention, Alerts, Collections, Library), then Garden sensors when Telldus Live or RainPoint Home is set up, then the Care Calendar bar, shortcuts Add Tree, Add Work, Take Photo, Notes, then My Trees and Recent activity.
    Home doorways, in order: Garden (Trees, Projects, Collections, Locations, Greenhouses, Gardens), Nursery (Seeds, Cuttings, Air Layers), Yamadori, Inventory (Pots, Soil, Soil Mixes, Fertilizers, Wire, Tools, Chemicals, Consumables — no Tables, no Stock Report), Economy, Media (Images only), Knowledge (BonsAI, Bonsai Handbook, Care Calendar, Species Library, Fertilizer Guides, Seed Stratification).

    The BonsAI tab opens the Ask helper for the screen you were on. Full BonsAI is a Home Knowledge doorway. Tasks tab uses the same horizons as Mac. Search finds trees, gardens, collections, pots, yamadori, seeds, projects, propagation, work, inventory, soil, tasks, images, Handbook, Species Library, and places.

    More contains Trees, Care, and My World. It does not contain Weather, Collections, Yamadori, Inventory, Knowledge, or BonsAI. My World on iPhone is the same list as Mac, opened from More → My World. Library export/import is My World → Library Management.
    """
}
