//
//  DesignGuidelines.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Design Guidelines.
//  Shape areas show excerpts and link here.
//

import Foundation

enum DesignGuidelineSection: String, CaseIterable, Identifiable, Hashable, Sendable {
    case frontSelection
    case overallSilhouette
    case nebari
    case trunk
    case trunkMovement
    case taper
    case primaryBranches
    case secondaryBranches
    case ramification
    case apex
    case branchDevelopment
    case grafting
    case deadwood
    case wiring

    var id: Self { self }

    var title: String {
        switch self {
        case .frontSelection: "Front Selection"
        case .overallSilhouette: "Overall Silhouette"
        case .nebari: "Nebari"
        case .trunk: "Trunk"
        case .trunkMovement: "Trunk Movement"
        case .taper: "Taper"
        case .primaryBranches: "Primary Branches"
        case .secondaryBranches: "Secondary Branches"
        case .ramification: "Ramification"
        case .apex: "Apex"
        case .branchDevelopment: "Branch Development"
        case .grafting: "Grafting"
        case .deadwood: "Jin, Shari, Deadwood"
        case .wiring: "Wiring and Bending"
        }
    }

    var systemImage: String {
        switch self {
        case .frontSelection: "triangle"
        case .overallSilhouette: "mountain.2"
        case .nebari: "arrow.down.to.line"
        case .trunk: "line.diagonal"
        case .trunkMovement: "waveform.path"
        case .taper: "arrow.down.right"
        case .primaryBranches: "leaf"
        case .secondaryBranches: "leaf.fill"
        case .ramification: "circle.grid.3x3"
        case .apex: "arrow.up"
        case .branchDevelopment: "arrow.down.forward"
        case .grafting: "arrow.triangle.merge"
        case .deadwood: "leaf.slash"
        case .wiring: "circle.hexagongrid"
        }
    }
}

struct DesignGuidelineEntry: Hashable, Sendable {
    var section: DesignGuidelineSection
    var excerpt: String
    var paragraphs: [String]
    var onTheTree: String
}

enum DesignGuidelines {
    static let chapterTitle = "Design Guidelines"

    static let introduction: [String] = [
        "These are guidelines, not laws. They help you see. They are stronger when you are building a classical tree or preparing for exhibition, and weaker on yamadori, bunjin, and material that already has character. A young tree follows them more closely. An old tree may break them when the break is readable.",
        "Use them as a check, not as a recipe. Ratios and branch-placement conventions are visual teaching aids, not universal measurements. Bonsai Forms, Styles & Silhouette teaches how the whole tree is read. Bonsai Artistry & the Bonsai Eye trains the judgement that decides which guideline the tree should follow.",
        "For a general introduction to bonsai design and its conventions, see Virginia Tech Extension, “The Art of Bonsai”: https://www.pubs.ext.vt.edu/426/426-601/426-601.html. Traditions vary by artist, school and purpose; these guidelines are Bonsai World’s original educational synthesis. Reviewed 16 November 2026."
    ]

    static let entries: [DesignGuidelineEntry] = [
        DesignGuidelineEntry(
            section: .frontSelection,
            excerpt: "Choose the front first. Everything else is read from that view.",
            paragraphs: [
                "Choose the front first. Nebari, movement, first branch, and apex are all read from that view.",
                "A slight lean toward the viewer invites. Eye-poking roots or branches — aimed straight at the viewer — close the tree instead."
            ],
            onTheTree: "If the front is undecided, do not lock branch decisions yet."
        ),
        DesignGuidelineEntry(
            section: .overallSilhouette,
            excerpt: "An uneven triangle, not a Christmas tree. Flow from base to apex; one crown.",
            paragraphs: [
                "The outline should be an uneven triangle, not a symmetrical Christmas tree. The longest and shortest sides create tension.",
                "Flow should run from nebari and the first trunk movement through to the apex. An apex that turns back on the trunk, or a trunk line that folds into a C-curve, stops the eye.",
                "One apex. Competing tops split the tree. Keep a second crown only when the material makes that reading honest — twin trunk, group, or a break you are choosing to keep.",
                "Bonsai Forms, Styles & Silhouette develops this outline as composition: triangle as a guide, not geometry to copy."
            ],
            onTheTree: "Check the outline before you check individual branches."
        ),
        DesignGuidelineEntry(
            section: .nebari,
            excerpt: "The base anchors the tree. Roots radiate; nothing points at the viewer.",
            paragraphs: [
                "The base often anchors the composition through trunk flare and a visible spread of roots. The amount and shape of flare depend on species and design; some convincing trees have a quieter root base.",
                "Look for roots that help the tree feel stable from the chosen front. A single dominant root, gaps or roots pointing toward the viewer can distract, but are design questions to assess rather than automatic defects."
            ],
            onTheTree: "Walk around the base before you commit to the front."
        ),
        DesignGuidelineEntry(
            section: .trunk,
            excerpt: "Taper up. Ratios are a start, not a target. Twin trunks divide at the base.",
            paragraphs: [
                "Taper commonly narrows as the trunk rises. Reverse taper can distract from the trunk line, but may be retained when deadwood, jin, a graft, or the tree’s history makes it visually convincing.",
                "Height versus thickness is a starting point, not a target. Classical teaching often uses about six times the trunk caliper. Squat trees, cascades, and massive trunks can be shorter; bunjin and slender literati can be taller. Judge by expression, not by the ruler.",
                "For formal and informal upright, the apex sits roughly over the base. Cascade and slanted trees follow a different axis.",
                "A classic twin-trunk composition often has two trunks arising close to the base, which helps them read as one planting. Other group and multi-trunk forms may have different origins; aim for a clear visual relationship rather than treating one junction height as mandatory."
            ],
            onTheTree: "If the trunk already has character, do not chase a textbook ratio."
        ),
        DesignGuidelineEntry(
            section: .trunkMovement,
            excerpt: "Make movement readable. Use curves that support the trunk line.",
            paragraphs: [
                "Check the trunk from several angles. A forward bulge may obscure depth in a classical front, but a forward movement can be intentional when it supports the design.",
                "In informal upright, a clear sequence of curves is often easier to read than repeated identical bends. Curve size and direction do not have to follow a fixed rhythm.",
                "A line that doubles back can interrupt flow, although a deliberate loop or return may be part of a distinctive design. Judge whether the movement reads clearly from the chosen front."
            ],
            onTheTree: "Trace the line from base to apex with one finger. If it loops, simplify."
        ),
        DesignGuidelineEntry(
            section: .taper,
            excerpt: "Thin as it rises. Reverse taper needs a reason. Branches must not overpower the trunk.",
            paragraphs: [
                "A trunk that narrows toward the apex is a common visual convention. Reverse taper may distract when it has no clear explanation, but the artist can retain it when it contributes to the tree’s character.",
                "Branch thickness usually reads best in proportion to the trunk at the point where the branch sits. A branch around one third of the trunk’s thickness is a rough teaching reference, not a cutoff; age, species, taper and the intended design all affect the reading."
            ],
            onTheTree: "Compare each primary to the trunk beside it, not to an average of the whole tree."
        ),
        DesignGuidelineEntry(
            section: .primaryBranches,
            excerpt: "One per position. Alternate. Outside the curve. Air between the tiers.",
            paragraphs: [
                "In many upright designs, avoid a wheel-and-spoke whorl or two opposing branches at exactly the same level; staggering them can create clearer depth. Retain a whorl or paired branch only when it serves the material and remains readable.",
                "Crossing branches can obscure the trunk or foliage structure. They may still be useful when one sits clearly in depth or the crossing is temporary during development.",
                "No eye-poking branches. The first and second branches may sit slightly forward of the mid-line to open the tree; they should not point at the face.",
                "Placing the first branch around one third of the height is a traditional teaching scaffold for some young upright designs. Branch position should follow the trunk line, species and available structure; do not move or remove a useful branch to satisfy the fraction.",
                "Spacing later branches at roughly one third of the remaining distance is another visual starting point, not a measured requirement.",
                "Alternating left, right and back branches can establish depth. The back branch may sit near the trunk line when it strengthens the composition; a fixed 120° arrangement is not required.",
                "Branches sit on the outside of the curves, not in the belly.",
                "They should alternate visually. Parallel branches in the same plane read as a ladder, not as a tree.",
                "They diminish in size and caliper as they rise. The apex is the young part of the tree.",
                "Leave space between the tiers — enough air that the eye can pass through. Continuous pads without negative space become a bush."
            ],
            onTheTree: "If a branch fights the trunk, the branch usually goes."
        ),
        DesignGuidelineEntry(
            section: .secondaryBranches,
            excerpt: "Same logic as primaries. Build a pad; no shoots straight up or down through it.",
            paragraphs: [
                "Secondary branches follow the same logic as primaries: alternate left and right, build the pad.",
                "Do not let secondaries run straight up or straight down through the pad. That destroys the plane of the foliage."
            ],
            onTheTree: "A pad is a plane with depth, not a cluster of twigs."
        ),
        DesignGuidelineEntry(
            section: .ramification,
            excerpt: "Denser, smaller, still with gaps. Stop before the outline goes solid.",
            paragraphs: [
                "Finer branching continues the same diminution: shorter, thinner, more frequent as you move out and up.",
                "Negative space still matters at this scale. Ramification should densify the pad, not fill every gap."
            ],
            onTheTree: "Stop before the silhouette turns solid."
        ),
        DesignGuidelineEntry(
            section: .apex,
            excerpt: "One apex, over the base on uprights, slightly toward the viewer. The crown may rise.",
            paragraphs: [
                "One apex, finishing in the direction set by the base.",
                "It should lean slightly toward the viewer. On formal and informal upright, it sits over the base.",
                "Near and in the apex, branches may be horizontal or even rise. That is the young part of the tree; forcing every tip down makes the crown look old in the wrong way."
            ],
            onTheTree: "If two tops compete, choose."
        ),
        DesignGuidelineEntry(
            section: .branchDevelopment,
            excerpt: "Down and out for age; the crown stays younger. Cascade is not a mirrored upright.",
            paragraphs: [
                "Downward branch lines can suggest age in some traditional designs, while ascending growth can suggest youth or vigour. Neither angle proves age. Preserve species-typical growth and the intended character rather than wiring every branch downward.",
                "Cascade follows the same branch logic as an upright, except the trunk moves down. Do not mirror an upright and call it cascade.",
                "In twin trees or groups, branches that cross between trunks can obscure the relationship. Keep them only when they add readable depth and do not tangle the silhouette."
            ],
            onTheTree: "Development stage first, then style, then these guidelines."
        ),
        DesignGuidelineEntry(
            section: .grafting,
            excerpt: "The join should disappear, or sit low in the nebari.",
            paragraphs: [
                "A graft should disappear. Match understock and scion so the join is quiet, or place it low enough to lose it in the nebari.",
                "A visible graft collar is a design problem, not only a technical one."
            ],
            onTheTree: "If the join will always show, plan the front so it does not sit on the viewing line."
        ),
        DesignGuidelineEntry(
            section: .deadwood,
            excerpt: "If deadwood is part of the design, let the chosen view explain it.",
            paragraphs: [
                "When jin or shari is a deliberate feature, the front should reveal enough of it to make its relationship to the living trunk legible. Some trees do not need prominent deadwood, and a feature need not dominate the front.",
                "Deadwood in this Handbook develops jin, shari and uro as story — not as carving for its own sake."
            ],
            onTheTree: "Check whether the deadwood supports the chosen front and overall story."
        ),
        DesignGuidelineEntry(
            section: .wiring,
            excerpt: "Wire to set readable movement. Do not add curves just because you can.",
            paragraphs: [
                "Wiring is how you set angle and flow. It serves the guidelines above; it is not a separate aesthetic.",
                "Bend for movement that can be read. Do not add curves because wire makes it possible."
            ],
            onTheTree: "If the wire is the only reason for the curve, the curve is probably too much."
        )
    ]

    static func entry(for section: DesignGuidelineSection) -> DesignGuidelineEntry {
        guard let match = entries.first(where: { $0.section == section }) else {
            preconditionFailure("Missing Design Guidelines entry for \(section.rawValue)")
        }
        return match
    }

    static func section(for area: ShapingAreaID) -> DesignGuidelineSection {
        switch area {
        case .frontSelection: .frontSelection
        case .overallSilhouette: .overallSilhouette
        case .nebari: .nebari
        case .trunk: .trunk
        case .trunkMovement: .trunkMovement
        case .taper: .taper
        case .primaryBranches: .primaryBranches
        case .secondaryBranches: .secondaryBranches
        case .ramification: .ramification
        case .apex: .apex
        case .branchDevelopment: .branchDevelopment
        case .grafting, .threadGrafting: .grafting
        case .deadwood, .shari, .jin: .deadwood
        case .wiring, .bending: .wiring
        }
    }

    static func excerpt(for area: ShapingAreaID) -> String {
        entry(for: section(for: area)).excerpt
    }
}
