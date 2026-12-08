//
//  TreeHealthBodyKnowledge.swift
//  Bonsai World
//
//  Lessons 01–07 and 09–13. Original handbook text.
//  08 Pests stays in TreeHealthPestsKnowledge.swift.
//  Photographs are Wikimedia Commons examples. Captions name the host,
//  the photographer and the licence. A resemblance is a hint, not a diagnosis.
//

import Foundation

extension TreeHealthKnowledge {

    // MARK: - 01 Overview

    static let overview = TreeHealthLesson(
        id: "overview",
        number: 1,
        title: "Overview",
        summary: "The best time to notice a problem is before it becomes a crisis.",
        sections: [
            TreeHealthSection(
                id: "communicating",
                heading: "A healthy bonsai is communicating",
                paragraphs: [
                    "Leaves, needles, shoots, bark, soil and water use are how a tree reports its condition. Health work is learning that report, not hunting for a crisis every morning.",
                    "Three questions organise this chapter. What has changed? What could cause that change? What is the next useful step — including waiting?",
                    "Do not treat a symptom before trying to understand the cause. A product, a heavier watering, or a root inspection can add a second problem to the first."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "before-crisis",
                        title: "Bonsai World principle",
                        body: "The best time to notice a problem is before it becomes a crisis."
                    )
                ]
            ),
            TreeHealthSection(
                id: "healthy",
                heading: "What a healthy bonsai looks like",
                paragraphs: [
                    "Healthy means appropriate for this species, this season and this stage of training. It does not mean constant growth, a dark green colour on every species, or a tree that never drops a leaf.",
                    "Useful signs of a tree that is coping: shoots that match the season, foliage colour that matches this tree’s own history, water use that is steady for the weather, and no new pest colonies or spreading dead patches.",
                    "A pine in winter, a deciduous tree in autumn and a recently repotted tree are all allowed to look quieter than they did in early summer. Species Library describes the seasonal pattern. The tree’s own photos and notes describe this individual."
                ],
                bullets: [
                    "Growth that fits the season, including rest",
                    "Foliage colour that matches this tree, not a generic green",
                    "Water use that tracks weather and pot size",
                    "Bark and deadwood that are stable, not newly soft or weeping",
                    "No expanding colonies of insects or spreading lesions"
                ],
                callouts: [
                    TreeHealthCallout(
                        id: "cause-first",
                        title: "Bonsai World principle",
                        body: "Do not treat a symptom before trying to understand the cause."
                    )
                ]
            ),
            TreeHealthSection(
                id: "baseline",
                heading: "Know what is normal for this tree",
                paragraphs: [
                    "The useful comparison is yesterday’s version of this tree, not a photograph of someone else’s specimen. Learn how fast the soil usually dries, which inner leaves it sheds, when the candles or buds move, and what the winter colour is.",
                    "Write the baseline down when you notice it. A note from June makes a September change readable. Garden → Trees holds that history. Care → Health is where trees marked Needs Attention or Recovering stay visible."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "know-the-tree",
                        title: "Bonsai World principle",
                        body: "Health problems are easier to recognise when you know the tree before it becomes unhealthy."
                    )
                ]
            ),
            TreeHealthSection(
                id: "statuses",
                heading: "The four health statuses",
                paragraphs: [
                    "The tree profile uses four statuses and no others. Thriving, Stable, Needs Attention and Recovering. Thriving and Stable mean no known problem. Needs Attention means something is being watched or worked on. Recovering means the tree is coming back from stress or work.",
                    "Quarantine is a place and a period of watching, not a fifth status. Do not invent a parallel label in notes that Care and Dashboard cannot see."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "where-else",
                heading: "Where the how-to lives",
                paragraphs: [
                    "This chapter decides what you are looking at. Watering, Soil & Substrate, Repotting, Fertilizing, Pruning and Wiring describe the work. Seasonal Care covers weather and winter. Pests and Diseases in this chapter stay at recognition and proportionate response. They do not prescribe treatments."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 02 Early Warning Signs

    static let earlyWarning = TreeHealthLesson(
        id: "early-warning",
        number: 2,
        title: "Early Warning Signs",
        summary: "One symptom does not automatically provide one diagnosis. Observe, investigate, then respond.",
        sections: [
            TreeHealthSection(
                id: "signs",
                heading: "Changes worth a second look",
                paragraphs: [
                    "A warning sign is a change from this tree’s normal, not a colour you dislike. Unexpected leaf drop, yellowing, browning, wilting, weak shoots, spots, distorted new growth, visible insects, webbing, sticky residue, or a sudden change in how fast the pot dries all deserve a note.",
                    "Yellow leaves do not automatically mean nutrient deficiency. Leaf drop does not automatically mean disease. Weak growth does not automatically mean the tree needs fertilizer. Wilting does not automatically mean the pot is dry."
                ],
                bullets: [
                    "Leaves or needles yellowing, browning, or falling outside the normal season",
                    "New shoots that stall, distort, or stay pale",
                    "Spots, powder, pustules, or soft wet patches that spread",
                    "Insects, cast skins, webbing, honeydew, or sooty mould",
                    "Soil that stays wet far longer than usual, or dries much faster",
                    "A branch that fails to leaf out while the rest of the tree does"
                ],
                callouts: [
                    TreeHealthCallout(
                        id: "not-diagnosis",
                        title: "Bonsai World principle",
                        body: "Symptoms are information. They are not automatically diagnoses."
                    )
                ]
            ),
            TreeHealthSection(
                id: "pattern",
                heading: "Pattern matters more than the colour",
                paragraphs: [
                    "Ask where the change sits before you name it. Old inner leaves on a juniper or a deciduous tree often shed as a normal clean-out. The same yellowing on this year’s shoot tips is a different problem.",
                    "One branch points toward a local injury, a canker, a girdling wire, or a root sector that serves that branch. The whole crown at once points toward water, roots, a recent move, heat, frost, or a systemic issue.",
                    "Speed matters. A change that appears the morning after a hot wind or a frost is environmental until proven otherwise. A change that creeps across the tree over weeks needs a closer look for pests, rot, or a failing root system."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "normal-change",
                heading: "Change that is often normal",
                paragraphs: [
                    "Autumn colour and leaf fall on deciduous trees, winter dulling of some conifer foliage, shedding of old inner needles, a pause after repotting, and slower growth in high heat can all be healthy behaviour.",
                    "Confirm the species and the season in Species Library before you treat a calendar event as a disease. If you are unsure, photograph it and look again in a few days. Spreading damage is the signal to act. A stable seasonal change is not."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 03 Diagnostic Framework

    static let diagnosticFramework = TreeHealthLesson(
        id: "diagnostic-framework",
        number: 3,
        title: "Diagnostic Framework",
        summary: "Diagnosis begins with observation, not treatment.",
        sections: [
            TreeHealthSection(
                id: "questions",
                heading: "Six questions before you act",
                paragraphs: [
                    "Work through these before you water differently, feed, spray, prune, or unpot. Write the answers. A week later you will not remember what the tree looked like on the first day."
                ],
                bullets: [
                    "What exactly has changed, and on which part of the tree?",
                    "When did it start, and is it still spreading?",
                    "What changed in watering, place, weather, soil, feeding, or recent work?",
                    "One leaf, one branch, one side, or the whole tree?",
                    "Can you see insects, webbing, lesions, soft bark, or a soil that will not dry?",
                    "Is this normal for this species in this season?"
                ],
                callouts: [
                    TreeHealthCallout(
                        id: "observation-first",
                        title: "Bonsai World principle",
                        body: "Diagnosis begins with observation, not treatment."
                    )
                ]
            ),
            TreeHealthSection(
                id: "order",
                heading: "A practical order of checks",
                paragraphs: [
                    "Start above the soil and with the last two weeks of care. Look at the foliage pattern, then the shoots, then the bark and any wire. Check whether the soil is actually dry, wet, or sour. Only then consider pests with a lens, and disease patterns that do not fit water or weather.",
                    "Unpotting is last, not first. A root look is justified when the top of the tree is declining and water, weather, and pests do not explain it, or when you already planned a repot. Do not disturb the roots to satisfy curiosity.",
                    "If two causes still fit, choose the response that is reversible. Move the tree out of harsh sun. Let a wet pot dry. Isolate it from the bench. Those steps can be undone. A heavy prune or a soil strip cannot."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "limits",
                heading: "What this framework cannot do",
                paragraphs: [
                    "Eye and lens will not name most fungi, bacteria, or viruses. Two leaf spots can look the same and have different causes. Nutrient patterns overlap with root damage and with cold soil.",
                    "When a valuable tree is declining fast, or the same problem is moving through the collection, ask a person who can see the tree: a local bonsai grower you trust, or a horticulturist. A handbook list is not a laboratory."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 04 Water-Related Problems

    static let waterProblems = TreeHealthLesson(
        id: "water-problems",
        number: 4,
        title: "Water-Related Problems",
        summary: "Both dry roots and damaged roots may wilt. The correct response depends on the cause.",
        sections: [
            TreeHealthSection(
                id: "too-much-too-little",
                heading: "Too much, too little, or roots that cannot drink",
                paragraphs: [
                    "Water trouble is the most common health problem in a pot. The pot is small, the drainage is either working or it is not, and the weather changes the demand every week.",
                    "Underwatering, waterlogging, a mix that sheds water, and roots that are already damaged can all end in a wilted crown. On a juniper, pine, maple, elm or beech the foliage dulls or wilts for those same reasons. The soil tells them apart. Adding water to every wilting tree is how dry trees are saved and wet trees are finished."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "wilt",
                        title: "Bonsai World principle",
                        body: "Wilting is a symptom. Drought and damaged roots can look the same from above."
                    )
                ]
            ),
            TreeHealthSection(
                id: "dry",
                heading: "When the pot is too dry",
                paragraphs: [
                    "A dry problem usually shows a light pot, soil that has pulled from the rim, and foliage that wilts or crisps while the mix is dusty below the surface. Water may run straight through a peat-heavy mix once it has fully dried, so the surface looks watered while the root ball is still dry.",
                    "The response is to rewet the whole root ball slowly, then return to the normal rhythm. Do not leave a recovered tree standing in a deep saucer for days. Watering in this Handbook covers how to judge the mix. This lesson only separates dry from the problems that look like dry."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "wet",
                heading: "When the pot stays wet",
                paragraphs: [
                    "A wet problem shows soil that is still saturated long after similar pots on the bench have dried, sometimes with a sour smell, algae, or fungus gnats. The crown may wilt even though the mix is wet, because damaged roots cannot take water up.",
                    "Stop adding water. Check that the drainage holes are open and that the pot is not sitting in a tray of runoff. Give the tree air and shade while the mix dries. If the crown keeps collapsing and the mix never dries, the root environment itself is the problem and Repotting applies — not another watering."
                ],
                bullets: [
                    "Drainage holes blocked by roots, mesh, or a compacted layer",
                    "A mix that has broken down into mud",
                    "A pot left in a cachepot or saucer of water",
                    "Daily watering by habit after the weather has cooled"
                ],
                callouts: []
            ),
            TreeHealthSection(
                id: "uneven",
                heading: "Uneven water and weather",
                paragraphs: [
                    "Wind, heat, a newly wired canopy, and a pot in full afternoon sun can double water use in a day. A week of rain can do the opposite. Read the soil, not the calendar.",
                    "One side of a root ball can be dry while the other is wet if water always hits the same edge. Soak the whole mass when you water, then let it drain."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 05 Root Health

    static let rootHealth = TreeHealthLesson(
        id: "root-health",
        number: 5,
        title: "Root Health",
        summary: "Many health problems begin below the soil surface. Do not disturb the roots to satisfy curiosity.",
        sections: [
            TreeHealthSection(
                id: "hidden",
                heading: "The hidden half of the tree",
                paragraphs: [
                    "Roots take up water and keep the tree anchored and fed. When they fail, the crown shows it late: wilting in a wet pot, weak shoots, a branch that dies while the rest hangs on, or a tree that stops using water.",
                    "Poor drainage, a compacted or broken-down mix, a pot that has become solid root, freezing of a container, and the stress of a recent repot are the usual reasons. A pathogen may be involved, but wet, airless soil is the condition that lets many root rots establish. Fix the conditions before you look for a name."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "curiosity",
                        title: "Bonsai World principle",
                        body: "Do not disturb the roots to satisfy curiosity."
                    )
                ]
            ),
            TreeHealthSection(
                id: "when-to-look",
                heading: "When a root inspection is justified",
                paragraphs: [
                    "Look at water use, drainage, weather, and the crown first. Unpot when those checks do not explain a real decline, after a known waterlogging, or at a repot you had already planned.",
                    "Do it in a season when the species can recover, with shade and aftercare ready. A midsummer strip of a weak tree to see the roots is often the injury that finishes it. Repotting covers the work. This lesson is the decision to wait."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "what-you-see",
                heading: "What healthy and failing roots tend to look like",
                paragraphs: [
                    "Live feeding roots are usually firm and light at the tips. Older woody roots are darker and still firm. Dead roots are soft, brown or black, and may smell sour. A few dark roots in an otherwise firm system are not a diagnosis of rot.",
                    "Wash only enough to see. Keep the tree moist and out of sun while it is bare. If most of the system is soft, reduce the foliage in proportion so the remaining roots are not asked to support a full crown, then follow the aftercare in Repotting. Do not add fertilizer to a tree with damaged roots."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "after",
                heading: "After you have seen the roots",
                paragraphs: [
                    "Record what you found and the date. Mark the tree Recovering in the profile so Care → Health keeps it in view. Watch water use. A tree with fewer roots needs less water than it did, and the usual schedule can waterlog what you just tried to save."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 06 Environmental Stress

    static let environmentalStress = TreeHealthLesson(
        id: "environmental-stress",
        number: 6,
        title: "Environmental Stress",
        summary: "Not every damaged tree is diseased. Sometimes the environment is the problem.",
        sections: [
            TreeHealthSection(
                id: "environment",
                heading: "The tree is answering the place it is in",
                paragraphs: [
                    "Heat, frost, wind, a sudden move, too little light, and sun on a tree that has been in shade all injure foliage and shoots without any pest or fungus. The damage often appears across several trees after the same weather, or on the side that faced the stress.",
                    "Not every damaged tree is diseased. Sometimes the environment is the problem. Treating a scorched tree as if it had a leaf disease does not undo the burn, and it can add stress."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "not-disease",
                        title: "Bonsai World principle",
                        body: "Not every damaged tree is diseased. Sometimes the environment is the problem."
                    )
                ]
            ),
            TreeHealthSection(
                id: "heat-sun",
                heading: "Heat, sun and wind",
                paragraphs: [
                    "Leaf scorch shows as dry pale or brown patches, often on the exposed side, after strong sun, hot wind, or a tree moved from shade into full light. Maple and beech show it on the leaf. Juniper and pine brown on the face that took the sun or the wind. The soil may still be moist. The tissue is already dead. It will not turn green again.",
                    "Move the tree to brighter shade, keep the root ball evenly moist, and leave the damaged leaves until you can see what the buds do. Stripping every scorched leaf on a weak tree removes the shade those leaves still cast. Seasonal Care and Watering cover the weather side of this."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "frost",
                heading: "Frost and cold pots",
                paragraphs: [
                    "Frost injury is often one-sided or on the newest growth, and it shows after a cold night. New maple, elm and beech leaves blacken. Juniper and pine brown on the windward face. A frozen pot can also kill roots while the top still looks unchanged for weeks.",
                    "Do not try to force growth with fertilizer. Protect the pot and the buds according to the species, then wait for the next growth flush before you cut. Winter Care is the programme surface. What looks like dieback in March may be a branch that leafs out in May."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "move",
                heading: "A sudden change of place",
                paragraphs: [
                    "Indoor to outdoor, greenhouse to open bench, or a dark winter corner into spring sun all count as a new climate. Give the tree a staged move. Pale stretched growth from low light will burn if it meets full sun in one day.",
                    "If only the newest leaves suffer, and the change of place is in the notes, treat it as adjustment. If the whole tree declines with no move and no weather event, go back to water, roots and pests."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 07 Nutrient-Related Problems

    static let nutrientProblems = TreeHealthLesson(
        id: "nutrient-problems",
        number: 7,
        title: "Nutrient-Related Problems",
        summary: "More fertilizer is not always the answer. Weak growth has more than one cause.",
        sections: [
            TreeHealthSection(
                id: "not-always-feed",
                heading: "More fertilizer is not always the answer",
                paragraphs: [
                    "Pale leaves and short shoots can mean the tree is short of nutrients. They can also mean cold soil, damaged roots, a pot that is too wet, a tree in too little light, or a species that is simply resting. Yellow leaves do not automatically mean nutrient deficiency.",
                    "Feeding a tree that cannot use the feed — wet roots, no growth, high heat, or the weeks after a hard repot — adds salt stress. Fertilizing and Fertilizer Guides cover feeding when the tree is growing and can take it up. This lesson is the decision to wait."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "not-feed",
                        title: "Bonsai World principle",
                        body: "Do not use more fertilizer to solve weak growth until you understand the cause."
                    )
                ]
            ),
            TreeHealthSection(
                id: "patterns",
                heading: "Patterns that suggest nutrition, and their limits",
                paragraphs: [
                    "A whole tree that has been in the same mix for years, growing more weakly and more palely each season, with healthy firm roots and a sensible watering rhythm, is the classic picture of a hungry tree. A return to a modest feeding programme in the growing season is reasonable.",
                    "Yellowing between the veins on new leaves, while the veins stay greener, is often discussed as an iron or manganese pattern. Maple can show it. Pine and juniper rarely do. Yellowing on them is more often roots, water, mites or the season. The pattern is also common in cold, wet conditions where the roots cannot take those elements up even when they are present. Changing the product without changing the cold wet pot does not fix it.",
                    "Older leaves yellowing first, while new shoots are still a decent colour, is a different pattern from a tree whose newest leaves emerge yellow. Do not treat either pattern as a named deficiency until water, roots, season and pH of the care have been considered. This chapter does not name doses."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "excess",
                heading: "Too much fertilizer",
                paragraphs: [
                    "Excess shows up as a white crust on the soil or pot, brown leaf margins, sudden leaf drop after a heavy feed, or a tree that wilts even though the mix is moist. Flush the pot thoroughly with plain water and stop feeding until new growth looks settled.",
                    "Organic cakes and liquid feeds can both be overdone in a small pot. More is not a stronger tree. Care → Fertilizing is where the programme lives, not in a rescue dose."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 09 Diseases & Visible Symptoms

    static let diseasesAndSymptoms = TreeHealthLesson(
        id: "diseases-symptoms",
        number: 9,
        title: "Diseases & Visible Symptoms",
        summary: "Many symptoms that look like disease may be stress, roots or watering. Do not diagnose from one photograph.",
        sections: [
            TreeHealthSection(
                id: "disease",
                heading: "When the problem may be biological",
                paragraphs: [
                    "Fungi and, less often, bacteria cause most of the diseases a grower can actually see on a bonsai. Viruses and similar agents are rarely something you can confirm by eye. A distorted leaf is not a virus diagnosis.",
                    "The same spot can be a fungus, a bacterium, an insect, or dead tissue from sun or frost. Symptoms alone are not sufficient for a reliable diagnosis. This chapter does not prescribe treatments.",
                    "The photographs follow juniper, pine, maple and beech. Chinese elm is one of the trees to check, and this lesson has no separate photograph of it. Korean beech is included with beech. A resemblance is a reason to look closer, not a name for your tree. Do not name a pathogen from one photograph."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "spots",
                heading: "Leaf spots — Bladflekker",
                paragraphs: [
                    "Leaf spots are discrete marks: round or angular, sometimes with a darker edge or a pale centre. They may stay few, or they may multiply in wet, still air. On maple, thick black raised patches are tar spot. That is common on Norway maple and uncommon on the Japanese maple used for most bonsai. Chinese elm can carry small dark leaf spots. Juniper and pine do not make this kind of leaf patch.",
                    "A handful of old spots on a tree that is otherwise growing are often a record of a wet week, not an emergency. Spots that increase each week, especially on new leaves, deserve less leaf wetness, more space between trees, and removal of the worst fallen leaves. Cutting every spotted leaf off a small tree can do more harm than the spots."
                ],
                bullets: [],
                callouts: [],
                figures: [
                    TreeHealthFigure(
                        id: "health_leaf_spot",
                        assetName: "health_leaf_spot",
                        caption: "Maple tar spot (Rhytisma acerinum): thick black patches on a maple leaf. Photograph: Saforrest. CC BY-SA 3.0; in-app file resized. The Commons page has conflicting host-species descriptions, so this image is not labelled as a specific maple species. A black patch is a pointer, not a diagnosis.",
                        sourceURL: "https://commons.wikimedia.org/wiki/File:Black_tar_spot_on_sugar_maple.jpg",
                        licenseURL: "https://creativecommons.org/licenses/by-sa/3.0/"
                    )
                ]
            ),
            TreeHealthSection(
                id: "mildew",
                heading: "Powdery mildew — Meldugg",
                paragraphs: [
                    "Powdery mildew looks like a white dust that sits on the leaf surface and can often be wiped with a finger. Maple shows it. Beech can. Juniper and pine do not wear this dust. It is favoured by humid air around the leaf, not by rain-soaked foliage, and it is common when nights are cool and days are warm.",
                    "Improve air movement and avoid crowding. A light wipe or a water rinse removes the visible dust. It does not guarantee the fungus is gone. Watch the next leaves. Do not defoliate a weak tree to get rid of mildew."
                ],
                bullets: [],
                callouts: [],
                figures: [
                    TreeHealthFigure(
                        id: "health_mildew",
                        assetName: "health_mildew",
                        caption: "Powdery mildew (Sawadaea tulasnei) on a Norway maple leaf. Photograph: Jerzy Opioła. CC BY-SA 4.0; in-app file resized. Japanese maple can show powdery growth too; white surface growth is a pointer, not a diagnosis.",
                        sourceURL: "https://commons.wikimedia.org/wiki/File:Powdery_Mildew_Acer_DK43_(2).jpg",
                        licenseURL: "https://creativecommons.org/licenses/by-sa/4.0/"
                    )
                ]
            ),
            TreeHealthSection(
                id: "rust",
                heading: "Rust — Rustsopp",
                paragraphs: [
                    "On juniper, rust shows as bright orange, jelly-like horns on a swelling in the foliage, usually in spring. Pine, maple, elm and beech do not carry that gall. Other rusts make orange pustules on leaves of other plants. The colour sits in raised spots or horns, not as a general stain.",
                    "Remove the worst affected leaves if the tree can spare them, keep fallen foliage out of the pot, and give the tree air. Some rusts alternate between two kinds of host plant. If the same species on the bench is clean and only one tree is rusty, you are not looking at a bench-wide event yet — but do not brush past the neighbours without looking."
                ],
                bullets: [],
                callouts: [],
                figures: [
                    TreeHealthFigure(
                        id: "health_juniper_rust",
                        assetName: "health_juniper_rust",
                        caption: "Juniper rust (Gymnosporangium clavariiforme): orange horns on juniper foliage. Photograph: Bernard Dupont. CC BY-SA 2.0; in-app file resized. A brown cone is not this. The orange horns are the pointer. They do not name every rust, and they do not appear on pine, maple, elm or beech.",
                        licenseURL: "https://creativecommons.org/licenses/by-sa/2.0/"
                    )
                ]
            ),
            TreeHealthSection(
                id: "grey",
                heading: "Grey mould in cool, crowded growth",
                paragraphs: [
                    "In cool, damp, still conditions, soft growth and wounded tissue can collapse under a grey fuzzy mould. This is uncommon on juniper, pine, maple, elm and beech. It shows up when soft new growth is kept crowded and wet, more often in a stagnant cover than on an open bench.",
                    "Take off the mouldy parts, stop wetting the foliage, and give the tree space and air. Do not enclose a wet tree in a stagnant cover. This description is a pattern, not a laboratory identification."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "needles",
                heading: "Needle browning on conifers",
                paragraphs: [
                    "Inner needles that brown and shed on a cycle are often normal. A whole branch that browns, needles that spot and then cast early, or a one-sided burn after wind or sun are different events and they are not the same disease.",
                    "Check for spider mites and scale before you call needle browning a fungus. Both are common and visible with a lens. If mites and weather do not fit, and the browning keeps advancing into this year’s growth, isolate the tree and ask someone who knows that species. Do not spray a guess across the conifer bench."
                ],
                bullets: [],
                callouts: [],
                figures: [
                    TreeHealthFigure(
                        id: "health_needles",
                        assetName: "health_needles",
                        caption: "Lophodermium pinastri. Photograph: USDA Forest Service, North Central Research Station Archive / Forestry Images, image 1406070. CC BY 3.0 US; in-app file resized. Compare with the source image before relying on fine symptom details; evenly ageing inner needles can be normal.",
                        sourceURL: "https://commons.wikimedia.org/wiki/File:Lophodermium_pinastri.jpg",
                        licenseURL: "https://creativecommons.org/licenses/by/3.0/us/"
                    )
                ]
            ),
            TreeHealthSection(
                id: "dieback",
                heading: "Branch dieback and cankers — Kreftsår",
                paragraphs: [
                    "A canker is a defined patch of dead bark, sometimes sunken, sometimes with a ridge of living bark around it. Dieback is the result you see in the twigs. Causes include fungi, a wound that dried out, a wire that bit in, frost, and roots that no longer feed that sector.",
                    "Cut back to healthy wood only when you can see a clear margin and the tree is strong enough. Clean the tool before the next tree. Removing the dead twig does not cure a wet root system or a trunk canker below the cut. Watch whether the margin stops."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "collar",
                heading: "Root and collar rot",
                paragraphs: [
                    "Dark, soft bark at the soil line, a sour pot, and a crown that wilts while the mix stays wet belong together. The organisms involved usually need that airless wetness. Naming the fungus does not change the first response: drainage, less water, and a root inspection only when the tree’s season and strength allow it.",
                    "A tree that has lost much of its root system will not be saved by foliage feeds or by a heavier crown. Reduce demand, keep the remaining roots airy, and mark the tree Recovering."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "whole",
                        title: "Bonsai World principle",
                        body: "A leaf problem may begin below the soil. Check the whole tree."
                    )
                ]
            ),
            TreeHealthSection(
                id: "sources",
                heading: "Sources and limits",
                paragraphs: [
                    "The patterns above follow the public diagnostic approach used by the University of California Statewide IPM Program and the Royal Horticultural Society: separate abiotic damage from pests and from disease, and do not identify a pathogen from a single symptom. Their pages were not copied.",
                    "The photographs that remain are juniper rust, maple mildew, maple tar spot and pine needles, plus woolly beech aphid in Pests. Each caption names the plant, the photographer and the licence. A garden plant was not used as a stand-in. Photograph your own tree, whole and close, and compare it with itself next week."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 10 Stress After Work

    static let stressAfterWork = TreeHealthLesson(
        id: "stress-after-work",
        number: 10,
        title: "Stress After Work",
        summary: "The tree needs time to respond. Avoid adding unnecessary stress during recovery.",
        sections: [
            TreeHealthSection(
                id: "recovery",
                heading: "Work is a stress, even when it was the right work",
                paragraphs: [
                    "Repotting, a hard prune, major wiring, a change of front, and air layering all ask the tree to rebuild. A pause in growth, a few dropped leaves, or slower water use can be the normal cost. Progressive dieback, a sour pot, or a collapse of the whole crown is not.",
                    "The tree needs time to respond. Avoid adding unnecessary stress during recovery. Do not stack a repot, a hard prune and a full wiring in one season because the calendar looked free."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "stack",
                        title: "Bonsai World principle",
                        body: "Do not stack treatments or major work without understanding their combined effect."
                    )
                ]
            ),
            TreeHealthSection(
                id: "after-repot",
                heading: "After repotting",
                paragraphs: [
                    "Keep the tree out of strong wind and hard sun. Water carefully: the new mix can look dry on top while the interior is still wet, or the opposite if the mix is coarse. Do not feed until you see the tree using water and pushing growth in a way that fits the species.",
                    "Mark it Recovering. Care → Health is the list that keeps it from being treated like a tree that can take more work. Repotting covers the technique. This lesson covers the weeks after."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "after-top",
                heading: "After pruning, wiring and defoliation",
                paragraphs: [
                    "A styled tree has fewer leaves and more exposed bark. It dries differently and it sunburns more easily. Loosen wire that starts to bite. Do not defoliate a tree that is already weak in order to see the branches.",
                    "If a wired branch dies back, consider whether the wire, the bend, or the roots are the cause before you wire the replacement shoot. Pruning and Wiring describe the work. Deadwood design waits until the living tissue is stable."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "watch",
                heading: "What to watch, and for how long",
                paragraphs: [
                    "There is no single number of weeks that fits every species. Watch until the tree is using water normally and has made the growth you expect for that season. For some trees that is this summer. For a collected or heavily worked conifer it can be the next year.",
                    "New buds are encouraging. They are not proof the roots have caught up. Keep the status at Recovering until the tree holds that growth, then return it to Stable."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 11 Prevention, Quarantine & Response

    static let preventionAndResponse = TreeHealthLesson(
        id: "prevention-response",
        number: 11,
        title: "Prevention, Quarantine & Response",
        summary: "Intervention should be appropriate, targeted and necessary. Observation can be the correct response.",
        sections: [
            TreeHealthSection(
                id: "prevention",
                heading: "Prevention is ordinary care",
                paragraphs: [
                    "The habits that prevent most trouble are dull: water according to the pot, keep air moving, do not crowd wet foliage, clean tools between trees after you have cut diseased wood, and look at the bench often enough to see a change.",
                    "The goal is not a sterile collection. A few leaf spots after a wet month are not a failure. A problem you notice in week one is manageable. The same problem discovered when three trees are involved is a different job. Tools & Equipment covers hygiene. Collection Management covers the walk."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "quarantine",
                heading: "Quarantine",
                paragraphs: [
                    "A new tree, or a tree you suspect is carrying pests or disease, stays apart from the main bench. Four weeks is a practical minimum for pests that need time to show, such as mealybug. It is not a guarantee, and it is not a health status.",
                    "Use the time to watch water use, new growth, and the undersides of leaves. Material & Sourcing covers inspection before you buy. Quarantine here is the same idea after the tree is yours: a separate place, a defined period, then a decision."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "treat",
                heading: "When to intervene",
                paragraphs: [
                    "Intervene when the problem is identified well enough to choose a fitting response, and when waiting is likely to cost the tree or the neighbours. A known aphid colony, a blocked drainage hole, a tree roasting in a new spot, or a branch that is clearly dead are all interventions you can justify.",
                    "Do not treat the whole collection because one tree looks off. This chapter does not prescribe treatments, products, or doses. If a product is appropriate, follow its own label and local rules, and only for the problem it is meant for."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "monitor",
                heading: "When watching is the right work",
                paragraphs: [
                    "Seasonal colour, a few old inner leaves, a bruise that is not spreading, and the first quiet week after a repot are reasons to record and look again. Ask whether it is worse than last time, whether the rest of the tree is sound, and whether this species does this every year."
                ],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "observation-work",
                        title: "Bonsai World principle",
                        body: "Observation is not doing nothing. Observation is collecting information."
                    )
                ]
            ),
            TreeHealthSection(
                id: "help",
                heading: "When to ask someone else",
                paragraphs: [
                    "Ask when the tree is declining quickly, when you cannot separate the likely causes, when several trees are affected, or when the tree matters too much to use as an experiment.",
                    "A local bonsai grower who can hold the pot, or a horticulturist, will see things a text cannot. Bring dates, photos of the whole tree and the detail, and a plain account of water, weather and recent work."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 12 Practice

    static let practice = TreeHealthLesson(
        id: "practice",
        number: 12,
        title: "Practice",
        summary: "Record what happened. Photograph the problem. Then watch whether it improves.",
        sections: [
            TreeHealthSection(
                id: "records",
                heading: "Write it on the tree, not in a second system",
                paragraphs: [
                    "Record the symptom, the date, what you checked, what you changed, and what happened next. That is how a repeated problem becomes visible.",
                    "Health on the tree uses Thriving, Stable, Needs Attention and Recovering. Care → Health lists the trees that need attention or are recovering, and the health tasks that are due. Do not keep a private scale that Dashboard cannot read."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "photos",
                heading: "Photograph the problem",
                paragraphs: [
                    "Take three frames: the whole tree, the affected part in context, and a close view. Photograph in the same light a week later. Memory will tidy the story. The pictures will not.",
                    "Media → Images is the place those frames belong, attached to the tree, not only in a camera roll."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "check",
                heading: "A bench check",
                paragraphs: [
                    "Walk the same way often enough that a change stands out. You are comparing each tree with itself."
                ],
                bullets: [
                    "Foliage — normal for this species and this season?",
                    "Shoots — growing, resting, or stalling?",
                    "Water use — faster, slower, or the same as the pots beside it?",
                    "Soil — draining, or staying wet and sour?",
                    "Bark and wire — new cracks, weeping, or wire biting?",
                    "Branches — dieback that was not there last time?",
                    "Pests — insects, skins, webbing, stickiness?",
                    "Place — sun, wind, frost, or a move since the last look?"
                ],
                callouts: []
            ),
            TreeHealthSection(
                id: "mistakes",
                heading: "Mistakes that make a small problem larger",
                paragraphs: [
                    "The expensive mistakes are actions taken to feel finished: feeding a yellow tree, soaking a wilted tree that is already wet, unpotting to look, pruning off every marked leaf, and bringing a new tree straight onto a crowded bench.",
                    "The other mistake is the opposite: seeing a spreading lesion or a colony and deciding it can wait because the tree still has some green. Record, isolate, and deal with the cause you can actually see."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "paths",
                heading: "What to get good at",
                paragraphs: [
                    "Early on, learn what normal is for your species and notice when a tree leaves it. That is the whole skill at the start.",
                    "Next, hold two possible causes at once and test the safer one first. Use the notes.",
                    "Later, the judgement is collection-wide: which tree can wait, which tree must move, and when the honest step is to ask for help."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )

    // MARK: - 13 Quick Guides

    static let quickGuides = TreeHealthLesson(
        id: "quick-guides",
        number: 13,
        title: "Quick Guides",
        summary: "A healthy bonsai is not a tree that never changes. It is a tree whose changes can be understood.",
        sections: [
            TreeHealthSection(
                id: "cards",
                heading: "Cards",
                paragraphs: [],
                bullets: [],
                callouts: [
                    TreeHealthCallout(
                        id: "card-look",
                        title: "Look before you treat",
                        body: "Symptoms are information. They are not automatically diagnoses."
                    ),
                    TreeHealthCallout(
                        id: "card-normal",
                        title: "Know your normal",
                        body: "The healthier your understanding of the tree, the earlier you notice change."
                    ),
                    TreeHealthCallout(
                        id: "card-whole",
                        title: "Check the whole tree",
                        body: "A leaf problem may begin below the soil."
                    ),
                    TreeHealthCallout(
                        id: "card-wilt",
                        title: "Wilting needs a soil check",
                        body: "Drought and damaged roots can look the same from above."
                    ),
                    TreeHealthCallout(
                        id: "card-feed",
                        title: "Do not feed a cause you have not named",
                        body: "Yellow leaves do not automatically mean nutrient deficiency."
                    ),
                    TreeHealthCallout(
                        id: "card-prevention",
                        title: "Prevention starts with observation",
                        body: "Regular inspection is one of the most useful health tools."
                    ),
                    TreeHealthCallout(
                        id: "card-after",
                        title: "Monitor after action",
                        body: "Treatment is not the end of the process."
                    )
                ]
            ),
            TreeHealthSection(
                id: "if-you-see",
                heading: "If you see this, start here",
                paragraphs: [
                    "Wilting — Water-Related Problems, then Root Health if the pot is not dry.",
                    "Yellow leaves — Early Warning Signs, then Nutrient-Related Problems only after water, roots and season are considered.",
                    "Spots, powder or pustules — Diseases & Visible Symptoms. Confirm it is not sun, frost, or a pest.",
                    "Insects, webbing, sticky leaves — Pests.",
                    "Damage the morning after heat, frost or a move — Environmental Stress.",
                    "A quiet tree after repotting or hard work — Stress After Work, and mark it Recovering.",
                    "A new tree — Prevention, Quarantine & Response before it joins the bench."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "connections",
                heading: "Connections",
                paragraphs: [
                    "Watering — water stress and uptake. Care → Watering is the practical surface.",
                    "Soil & Substrate — drainage and the root environment.",
                    "Repotting — root work and the recovery that follows. Care → Repotting is the seasonal surface.",
                    "Fertilizing — feeding when the tree can use it. Care → Fertilizing is the programme surface.",
                    "Care → Seasonal Care and Care → Winter Care — weather and cold.",
                    "Bonsai Collection Management — quarantine and the bench overview.",
                    "Pruning — do not prune a diagnosis away. Defoliation is not a treatment for a weak tree.",
                    "Wiring — stress, and when to leave the tree alone.",
                    "Deadwood — living tissue comes before deadwood design.",
                    "Tools & Equipment — clean tools after diseased wood.",
                    "Species Library — what is normal for this species and season.",
                    "Garden → Trees — status, history and notes. Thriving, Stable, Needs Attention and Recovering.",
                    "Care → Health — the trees that need attention or are recovering.",
                    "Media → Images — the photographs you will compare later."
                ],
                bullets: [],
                callouts: []
            ),
            TreeHealthSection(
                id: "closing",
                heading: "Final principle",
                paragraphs: [
                    "A healthy bonsai is not a tree that never changes. It is a tree whose changes can be understood within the context of its species, season and environment.",
                    "Good health management means observing, investigating, and then acting with a reason. The better you know your trees, the earlier normal and not-normal separate."
                ],
                bullets: [],
                callouts: []
            )
        ]
    )
}
