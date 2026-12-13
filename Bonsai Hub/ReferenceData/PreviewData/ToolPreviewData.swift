//
//  ToolPreviewData.swift
//  Bonsai World
//
//  Seed Reference Data — Tool Groups, Tool Types, Tool Brands.
//  Stable name-based UUIDs so re-seeding does not break inventory links.
//

import Foundation

enum ToolPreviewData {
    static let namespace = UUID(uuidString: "10000000-0000-4000-8000-B07A010A3001")!

    static func groupID(named name: String) -> UUID {
        ReferencePreviewSeed.uuidV5(
            namespace: namespace,
            name: "group:\(ReferencePreviewSeed.normalized(name))"
        )
    }

    static func toolID(named name: String, group: String) -> UUID {
        ReferencePreviewSeed.uuidV5(
            namespace: namespace,
            name: "tool:\(ReferencePreviewSeed.normalized(group)):\(ReferencePreviewSeed.normalized(name))"
        )
    }

    static func brandID(named name: String) -> UUID {
        ReferencePreviewSeed.uuidV5(
            namespace: namespace,
            name: "brand:\(ReferencePreviewSeed.normalized(name))"
        )
    }

    // MARK: - Groups

    private static let groupNames: [String] = [
        "Pliers",
        "Scissors",
        "Cutters",
        "Splitters",
        "Saws",
        "Knives",
        "Carving Tools",
        "Rakes & Root Tools",
        "Sharpening Tools",
        "Maintenance & Supplies",
        "Safety Equipment"
    ]

    static let groups: [ToolGroup] = groupNames.enumerated().map { index, name in
        ToolGroup(id: groupID(named: name), name: name, sortOrder: index + 1)
    }

    // MARK: - Types

    private struct SeedTool {
        var group: String
        var name: String
        var aliases: String
    }

    private static let seedTools: [SeedTool] = [
        // Pliers
        .init(group: "Pliers", name: "Jin Pliers", aliases: "jin pliers"),
        .init(group: "Pliers", name: "Bent Jin Pliers", aliases: "bent jin pliers"),
        .init(group: "Pliers", name: "Angled Jin Pliers", aliases: "angled jin pliers"),
        .init(group: "Pliers", name: "Small Jin Pliers", aliases: "small jin pliers"),
        .init(group: "Pliers", name: "Large Jin Pliers", aliases: "large jin pliers"),
        .init(group: "Pliers", name: "Wire-Bending Pliers", aliases: "bending pliers, wire pliers"),

        // Scissors
        .init(group: "Scissors", name: "Pruning Shears", aliases: "shears, scissors, pruning scissors"),
        .init(group: "Scissors", name: "Standard Shears", aliases: "standard scissors"),
        .init(group: "Scissors", name: "Long Slim Twig Shears", aliases: "twig shears, long shears"),
        .init(group: "Scissors", name: "Leaf Cutter", aliases: "leaf scissors, leaf trimmer"),
        .init(group: "Scissors", name: "Shohin Shears", aliases: "shohin scissors"),
        .init(group: "Scissors", name: "Azalea Shears", aliases: "azalea scissors, satsuki shears"),

        // Cutters
        .init(group: "Cutters", name: "Large Concave Cutter", aliases: "branch cutter, concave cutter"),
        .init(group: "Cutters", name: "Small Concave Cutter", aliases: "small branch cutter"),
        .init(group: "Cutters", name: "Straight-Blade Concave Cutter", aliases: "straight concave cutter"),
        .init(group: "Cutters", name: "Knob Cutter", aliases: "knob cutter"),
        .init(group: "Cutters", name: "Root Cutter", aliases: "root cutters"),
        .init(group: "Cutters", name: "Large Wire Cutter", aliases: "wire cutters, large wire cutters"),
        .init(group: "Cutters", name: "Small Wire Cutter", aliases: "small wire cutters"),

        // Splitters
        .init(group: "Splitters", name: "Branch Splitter", aliases: "splitter"),
        .init(group: "Splitters", name: "Trunk Splitter", aliases: "trunk splitter"),
        .init(group: "Splitters", name: "Branch/Trunk Bending Lever", aliases: "bending lever"),
        .init(group: "Splitters", name: "Screw Clamp", aliases: "clamp, branch clamp"),

        // Saws
        .init(group: "Saws", name: "Large Folding Saw", aliases: "folding saw, pruning saw"),
        .init(group: "Saws", name: "Medium Folding Saw", aliases: "medium folding saw"),
        .init(group: "Saws", name: "Thin Pruning Saw", aliases: "thin saw"),
        .init(group: "Saws", name: "Sickle Saw", aliases: "sickle saw"),

        // Knives
        .init(group: "Knives", name: "Grafting Knife", aliases: "grafting knife"),
        .init(group: "Knives", name: "Sickle Knife", aliases: "sickle knife"),
        .init(group: "Knives", name: "Loop Knife", aliases: "loop knife"),
        .init(group: "Knives", name: "Straight Scalpel", aliases: "scalpel"),
        .init(group: "Knives", name: "Curved Scalpel", aliases: "curved scalpel"),

        // Carving Tools
        .init(group: "Carving Tools", name: "Rotary Tool", aliases: "Dremel, rotary, power carver"),
        .init(group: "Carving Tools", name: "Die Grinder", aliases: "die grinder"),
        .init(group: "Carving Tools", name: "Carving Hook", aliases: "carving hooks"),
        .init(group: "Carving Tools", name: "Carving Knife", aliases: "carving knives"),
        .init(group: "Carving Tools", name: "Carving Tool Set", aliases: "carving set"),
        .init(group: "Carving Tools", name: "Rotary Bit / Attachment", aliases: "bits, burrs, attachments"),

        // Rakes & Root Tools
        .init(group: "Rakes & Root Tools", name: "Tweezers with Spatula", aliases: "tweezers, spatula tweezers"),
        .init(group: "Rakes & Root Tools", name: "Root Hook", aliases: "root hook"),
        .init(group: "Rakes & Root Tools", name: "Small Root Rake", aliases: "root rake"),
        .init(group: "Rakes & Root Tools", name: "Large Root Rake", aliases: "large root rake"),
        .init(group: "Rakes & Root Tools", name: "Spear Plough", aliases: "spear plough, spear plow"),
        .init(group: "Rakes & Root Tools", name: "Soil Scoop", aliases: "scoop, soil scoop, chopsticks"),

        // Sharpening Tools
        .init(group: "Sharpening Tools", name: "Sharpening Stone", aliases: "whetstone, oilstone"),
        .init(group: "Sharpening Tools", name: "Grindstone", aliases: "grindstone"),
        .init(group: "Sharpening Tools", name: "Rust Eraser", aliases: "rust eraser"),

        // Maintenance & Supplies
        .init(group: "Maintenance & Supplies", name: "Raffia", aliases: "raffia"),
        .init(group: "Maintenance & Supplies", name: "Fusing Rubber Tape", aliases: "wire fuse tape, fusing tape"),
        .init(group: "Maintenance & Supplies", name: "Gauze", aliases: "gauze"),
        .init(group: "Maintenance & Supplies", name: "Infusion Hose", aliases: "infusion hose"),
        .init(group: "Maintenance & Supplies", name: "Wood Hardener", aliases: "wood hardener"),
        .init(group: "Maintenance & Supplies", name: "Jin Liquid", aliases: "jin sealant, jin liquid"),
        .init(group: "Maintenance & Supplies", name: "Disinfectant", aliases: "disinfectant"),
        .init(group: "Maintenance & Supplies", name: "Gun Oil", aliases: "gun oil"),
        .init(group: "Maintenance & Supplies", name: "Camellia Oil", aliases: "camellia oil, tsubaki oil"),
        .init(group: "Maintenance & Supplies", name: "Bicycle Tube", aliases: "bike tube, bicycle tube"),
        .init(group: "Maintenance & Supplies", name: "Nylon Brush", aliases: "nylon brush"),
        .init(group: "Maintenance & Supplies", name: "Brass Brush", aliases: "brass brush"),
        .init(group: "Maintenance & Supplies", name: "Steel Brush", aliases: "steel brush, wire brush"),
        .init(group: "Maintenance & Supplies", name: "Toothbrush", aliases: "toothbrush"),
        .init(group: "Maintenance & Supplies", name: "Coco Brush", aliases: "coco brush, coconut brush"),

        // Safety Equipment
        .init(group: "Safety Equipment", name: "Protective Glasses", aliases: "safety glasses, eye protection"),
        .init(group: "Safety Equipment", name: "Gas Torch", aliases: "torch, gas torch")
    ]

    static let all: [Tool] = seedTools.enumerated().map { index, row in
        Tool(
            id: toolID(named: row.name, group: row.group),
            name: row.name,
            groupID: groupID(named: row.group),
            searchAliases: row.aliases,
            sortOrder: index + 1
        )
    }

    // MARK: - Brands

    private static let brandNames: [String] = [
        "Kaneshin",
        "Okatsune",
        "Masakuni",
        "Yoshiaki",
        "Kiku",
        "Kanoto",
        "ARS",
        "Ryuga",
        "Joshua Roth",
        "Tian Bonsai",
        "Satsuki",
        "Butterfly",
        "Unbranded"
    ]

    static let brands: [ToolBrand] = brandNames.enumerated().map { index, name in
        ToolBrand(id: brandID(named: name), name: name, sortOrder: index + 1)
    }
}
