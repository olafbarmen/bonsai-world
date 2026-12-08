//
//  TreeHealthPestsKnowledge.swift
//  Bonsai World
//
//  Knowledge → Bonsai Handbook → Tree Health → 08 Pests.
//  Identification and proportionate response. No product doses.
//

import Foundation

extension TreeHealthKnowledge {
    static let pests = TreeHealthLesson(
        id: "pests",
        number: 8,
        title: "Pests",
        summary: "Identify the organism before you respond. One symptom is not a diagnosis.",
        sections: [
            introduction,
            aphids,
            scaleInsects,
            spiderMites,
            mealybugs,
            thrips,
            chewingInsects,
            understandingDamage,
            inspecting,
            prevention,
            response,
            speciesAndEnvironment,
            principle,
            sources
        ]
    )

    // MARK: Introduction

    private static let introduction = TreeHealthSection(
        id: "introduction",
        heading: "Start with identification",
        paragraphs: [
            "Pests are a normal challenge in bonsai cultivation. Small populations do not always threaten a tree, but unchecked infestations can weaken growth, damage foliage, affect branches and compromise the overall health of a bonsai.",
            "Successful pest management starts with accurate identification. Different pests cause different types of damage and require different responses. Treating symptoms without identifying their cause can waste time and potentially harm the tree.",
            "The objective is to recognise problems early, understand the pest involved and respond proportionately. The six groups below are common categories, not a complete list. This chapter does not prescribe treatments."
        ],
        bullets: [],
        callouts: []
    )

    // MARK: Six pests

    private static let aphids = TreeHealthSection(
        id: "aphids",
        heading: "Aphids — Bladlus",
        paragraphs: [
            "Aphids are small, soft-bodied insects in the family Aphididae (order Hemiptera). They are commonly green, black, brown, yellow or reddish, and they gather in colonies on young shoots, buds and the undersides of leaves.",
            "They feed by piercing plant tissue and sucking sap. Many species can increase quickly in favourable weather because females give birth to live young without mating. That is a common pattern, not a rule for every species or every season.",
            "On beech the usual aphid is woolly: white wax on the underside of the leaf. Korean beech is checked the same way. Maple and Chinese elm aphids are more often green or black and without that wax. Juniper and pine are more often troubled by scale and spider mites than by aphids. Do not assign a species from colour alone.",
            "One photograph shows pea aphids, so the insect itself is visible. The other shows woolly beech aphid on a beech leaf, which is the colony a beech grower actually finds. Neither photograph names the insect on a different tree."
        ],
        bullets: [
            "Clusters of small insects on new growth.",
            "Curled, distorted or stunted leaves.",
            "Sticky honeydew on leaves and branches.",
            "White shed skins around infested areas.",
            "Ant activity around affected trees."
        ],
        callouts: [],
        figures: [
            TreeHealthFigure(
                id: "pest_aphids",
                assetName: "pest_aphids",
                caption: "Pea aphids (Acyrthosiphon pisum) on lettuce. Photograph: Whitney Cranshaw, Colorado State University, Bugwood.org. CC BY 3.0 US; in-app file resized. This shows the insect, not a bonsai host.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Acyrthosiphon_pisum_2200056.jpg",
                licenseURL: "https://creativecommons.org/licenses/by/3.0/us/"
            ),
            TreeHealthFigure(
                id: "pest_beech_aphid",
                assetName: "pest_beech_aphid",
                caption: "Woolly beech aphid (Phyllaphis fagi) on the underside of a beech leaf. Photograph: Rosser1954. CC BY-SA 4.0; in-app file resized. White wax on the leaf underside is the pointer. Look for the same wax on Korean beech. Maple and elm aphids usually lack it.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Wooly_beech_aphids_(Phyllaphis_fagi)_on_a_beech_leaf_(Fagus_sylvatica).jpg",
                licenseURL: "https://creativecommons.org/licenses/by-sa/4.0/"
            )
        ]
    )

    private static let scaleInsects = TreeHealthSection(
        id: "scale",
        heading: "Scale Insects — Skjoldlus",
        paragraphs: [
            "Scale insects (superfamily Coccoidea) attach themselves to leaves, stems and branches. Adults often look like small, stationary bumps and may be mistaken for part of the bark or for a leaf scar.",
            "Two important groups are armoured scales (family Diaspididae) and soft scales (family Coccidae). Armoured scales develop a separate protective cover and generally do not produce honeydew. Soft scales have a softer covering and commonly produce honeydew.",
            "The mobile young are called crawlers. They settle, then lose the ability to walk as the cover develops. Finding only the covers does not show whether crawlers are still present.",
            "The photograph shows cycad scale on a palm leaf: many small, pale, fixed covers. Other scales are brown or grey and sit on woody stems. Cover colour alone is not an identification."
        ],
        bullets: [
            "Small brown, grey or whitish bumps on branches and leaves.",
            "Yellowing or weakened foliage.",
            "Sticky honeydew, particularly with soft scales.",
            "Black sooty mould growing on honeydew."
        ],
        callouts: [],
        figures: [
            TreeHealthFigure(
                id: "pest_scale_insects",
                assetName: "pest_scale_insects",
                caption: "Cycad scale (Aulacaspis yasumatsui) on a sago palm leaf. CC0 1.0; in-app file resized.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Cycad_scale_on_sago_palm_leaf_-_42465815824.jpg",
                licenseURL: "https://creativecommons.org/publicdomain/zero/1.0/"
            )
        ]
    )

    private static let spiderMites = TreeHealthSection(
        id: "spider-mites",
        heading: "Spider Mites — Spinnmidd",
        paragraphs: [
            "Spider mites are arachnids in the family Tetranychidae, not insects. Adults have eight legs. They are extremely small and often difficult to see without a hand lens.",
            "Web-spinning species feed by puncturing leaf cells and emptying them. That produces fine pale or yellow stippling. Heavier feeding can leave foliage bronze or dull. Fine silk between leaves and shoots appears in heavier infestations of species that spin webs. Webbing helps separate them from aphids and thrips, which do not make this silk.",
            "Warm, dry and dusty conditions favour them. Water-stressed plants are often more vulnerable. Common web-spinning species on garden plants cannot be reliably separated from one another by eye.",
            "The photograph shows gorse spider mite and its silk. It is a real spider mite with webbing. It is not proof that the same species is on a bonsai."
        ],
        bullets: [
            "Fine pale or yellow stippling on leaves.",
            "Bronze or dull-looking foliage.",
            "Fine webbing between leaves and shoots in heavier infestations.",
            "Tiny moving dots on leaf undersides."
        ],
        callouts: [],
        figures: [
            TreeHealthFigure(
                id: "pest_spider_mites",
                assetName: "pest_spider_mites",
                caption: "Gorse spider mite (Tetranychus lintearius) and silk webbing. Photograph: Tony Wills. CC BY 3.0; in-app file resized.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Tetranychus_lintearius_(cropped).jpg",
                licenseURL: "https://creativecommons.org/licenses/by/3.0/"
            )
        ]
    )

    private static let mealybugs = TreeHealthSection(
        id: "mealybugs",
        heading: "Mealybugs — Ullus",
        paragraphs: [
            "Mealybugs are soft-bodied insects in the family Pseudococcidae. They are covered in white wax and prefer sheltered places: leaf joints, branch junctions and the undersides of foliage.",
            "They suck sap and, like soft scales, can produce honeydew. Black sooty mould may then grow on that residue. White wax is also made by some scales, woolly aphids and whiteflies, so the wax alone is not enough. Look at the insect under it.",
            "Some mealybug species feed on roots. Root infestations can stay unnoticed until the tree loses vigour. Decline by itself does not prove that root mealybugs are present.",
            "The photograph shows a white, cotton-like colony in a leaf joint. The photographer identified the insects as citrus mealybug. A similar colony on a bonsai still needs to be examined."
        ],
        bullets: [
            "White, cotton-like clusters.",
            "Insects around leaf joints, branch junctions and beneath foliage.",
            "Sticky honeydew.",
            "Black sooty mould.",
            "Weak or distorted growth."
        ],
        callouts: [],
        figures: [
            TreeHealthFigure(
                id: "pest_mealybugs",
                assetName: "pest_mealybugs",
                caption: "Mealybugs in a leaf joint on Clivia. Photograph: Sinikka Halme. CC BY-SA 4.0; in-app file resized.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Citrus_mealybug_Planococcus_citrus_on_Clivia_miniata_04.jpg",
                licenseURL: "https://creativecommons.org/licenses/by-sa/4.0/"
            )
        ]
    )

    private static let thrips = TreeHealthSection(
        id: "thrips",
        heading: "Thrips — Trips",
        paragraphs: [
            "Thrips are very small, slender insects in the order Thysanoptera. Adults often have narrow, fringed wings. They puncture plant cells and suck out the contents.",
            "Feeding on leaves commonly leaves silvery or bronze patches, and tiny black spots of excrement. Feeding on developing shoots and buds can scar or distort new growth. Because they are small and move readily, a leaf can show damage when few insects remain on it.",
            "Not every thrips species damages plants, and silvery patches also have other causes. Find the insect, or the black spots together with the scarring, before treating the mark as thrips damage.",
            "The photograph shows thrips on a flower. It shows the insects. It does not show the silvery leaf scarring described above."
        ],
        bullets: [
            "Silvery or bronze patches on leaves.",
            "Distorted or scarred new growth.",
            "Small black spots of insect excrement.",
            "Tiny, elongated insects, often on leaf undersides."
        ],
        callouts: [],
        figures: [
            TreeHealthFigure(
                id: "pest_thrips",
                assetName: "pest_thrips",
                caption: "Thrips (order Thysanoptera) on a corn marigold. Photograph: Jules Verne Times Two. CC BY-SA 4.0; in-app file resized. The source is focus-stacked, not an unmanipulated single exposure.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Thrips_(Thysanoptera)_on_a_corn_marigold_(Glebionis_segetum),_Ponte_de_Sor,_Portugal_(approx._GPS_location)_julesvernex2.jpg",
                licenseURL: "https://creativecommons.org/licenses/by-sa/4.0/"
            )
        ]
    )

    private static let chewingInsects = TreeHealthSection(
        id: "chewing",
        heading: "Caterpillars and Chewing Insects — Larver og gnagere",
        paragraphs: [
            "Caterpillars are the larvae of moths and butterflies (order Lepidoptera). They, and some other insects, feed by chewing leaves, buds and young shoots. The missing tissue is the evidence of feeding. The insect may already have left.",
            "Dark droppings on leaves or under the branch support a chewing insect more than a hole by itself. Eggs or a larva, when you can find them, are stronger evidence still.",
            "Not all leaf damage is caused by insects. Mechanical damage, wind, sun, drought and disease can remove or brown tissue in ways that look similar. Match the damage to an animal before you treat it as a pest.",
            "The photograph shows a fox moth caterpillar eating a honeysuckle leaf. It illustrates chewing. It is not a bonsai pest list."
        ],
        bullets: [
            "Irregular holes in leaves.",
            "Missing sections of foliage.",
            "Damaged buds and shoots.",
            "Small dark droppings on leaves or beneath branches.",
            "Visible larvae or eggs."
        ],
        callouts: [],
        figures: [
            TreeHealthFigure(
                id: "pest_caterpillars",
                assetName: "pest_caterpillars",
                caption: "Fox moth caterpillar (Macrothylacia rubi) feeding on honeysuckle. Photograph: Jodelet/Lépinay. CC BY-SA 2.5.",
                sourceURL: "https://commons.wikimedia.org/wiki/File:Chenille_chevrefeuille.jpg",
                licenseURL: "https://creativecommons.org/licenses/by-sa/2.5/"
            )
        ]
    )

    // MARK: Damage, inspection, prevention, response

    private static let understandingDamage = TreeHealthSection(
        id: "damage",
        heading: "Understanding the damage",
        paragraphs: [
            "Pest damage falls into broad patterns. The pattern suggests where to look. It does not name the organism.",
            "Sap-feeding damage. Aphids, scale insects, mealybugs and spider mites feed on plant tissues. Leaves may discolour, growth may distort, vigour may fall, and leaves may drop early. Those outcomes also follow water stress, root trouble and heat.",
            "Chewing damage. Caterpillars and other chewing insects remove parts of leaves, buds and shoots. You usually see holes, missing tissue or damaged growing tips.",
            "Secondary effects. Some sap-feeding insects excrete honeydew, a sugary liquid. Black sooty mould can grow on it. Ants may visit the same insects for the honeydew. Sooty mould and ants point toward a honeydew producer. They do not identify which one.",
            "Symptoms alone are not sufficient for a reliable diagnosis. Always look for the pest itself or other supporting evidence."
        ],
        bullets: [],
        callouts: []
    )

    private static let inspecting = TreeHealthSection(
        id: "inspection",
        heading: "Inspecting your bonsai",
        paragraphs: [
            "Many of these animals spend most of their time under foliage or in tight joints. A quick look at the top of the canopy will miss them. A hand lens makes small insects and mites visible enough to judge.",
            "For suspected spider mites, hold a white sheet of paper under a branch and tap the branch. Tiny moving specks are easier to see against the white. Specks that do not move may be dust or debris.",
            "Bonsai Collection Management covers walking the benches. Care → Health lists trees already marked for attention."
        ],
        bullets: [
            "New shoots and developing buds.",
            "Undersides of leaves, and the tissue along the main veins.",
            "Leaf axils and branch junctions.",
            "Bark crevices and the edges of old wounds.",
            "Inner branches where foliage is dense.",
            "The soil surface, the root collar and the drainage openings."
        ],
        callouts: []
    )

    private static let prevention = TreeHealthSection(
        id: "prevention",
        heading: "Prevention and monitoring",
        paragraphs: [
            "New trees. Inspect a newly acquired tree before it joins an established collection. Where possible, keep it separate for approximately four weeks and keep looking. Eggs and immature stages may not be visible on the day the tree arrives. The Royal Horticultural Society describes the same idea for mealybug: isolate new plants for at least a month. Separation reduces risk. It does not prove the tree is free of pests.",
            "Regular monitoring. Walk the collection systematically. Inspect during the growing season, and look more often when the weather favours pests or when you have already found an infestation.",
            "Growing conditions. Give each species the water, light, nutrition and airflow it needs. Excessive nitrogen can push soft, sappy growth that some sap-feeding pests exploit. Remove dead foliage and accumulated debris.",
            "Collection hygiene. Clean tools and working surfaces. Do not move material from a suspect tree to another tree without looking at it."
        ],
        bullets: [],
        callouts: []
    )

    private static let response = TreeHealthSection(
        id: "response",
        heading: "Responding to an infestation",
        paragraphs: [
            "Use the steps in order. A later step does not replace identification. This chapter does not prescribe treatments.",
            "1. Confirm the identification. Do not assume that every white mark is a mealybug or every pale leaf is spider mites. Examine the tree and identify the cause.",
            "2. Isolate the affected tree. Move it away from healthy trees where that is practical. This matters most for mobile pests, and for infestations in a greenhouse or an indoor growing area.",
            "3. Assess the extent. Decide whether the problem is local or widespread. Check nearby trees, especially those of the same species.",
            "4. Consider proportionate measures. Depending on the pest and how far it has gone, physical removal, pruning affected material, or washing accessible pests from the tree may lower the population. Biological control may also be appropriate in a suitable greenhouse. Match any biological control to the pest and the conditions. Do not treat every tree because one tree is affected.",
            "5. Monitor the result. One inspection, or one intervention, does not show that the infestation is gone. Eggs, hidden individuals and immature stages may remain. Keep inspecting the tree and the plants near it.",
            "6. Escalate when necessary. For a persistent or severe infestation, seek reliable advice for that pest and that tree. Any plant protection product must be authorised for the intended use, suitable for the species, and applied strictly according to its label. Avoid indiscriminate pesticide use. Some broad-spectrum insecticides also kill predators and can be followed by a worse outbreak."
        ],
        bullets: [],
        callouts: []
    )

    private static let speciesAndEnvironment = TreeHealthSection(
        id: "species-environment",
        heading: "Species and environment matter",
        paragraphs: [
            "Pest pressure is not the same for every tree, every season or every bench.",
            "Deciduous trees, conifers and tropical species do not necessarily meet the same pests. Indoor trees and greenhouse collections may support pests through the year because the temperature stays favourable. Outdoor trees meet seasonal pests and also their predators. Temperature, humidity, airflow and watering all change how fast a population grows.",
            "A useful note of the problem records the tree species, whether it is indoors, in a greenhouse or outdoors, the season and temperature, any recent change in water or growing conditions, and what was seen or done last time. Care → Health is the place to keep that record."
        ],
        bullets: [],
        callouts: []
    )

    private static let principle = TreeHealthSection(
        id: "principle",
        heading: "Bonsai World principle",
        paragraphs: [
            "Early detection, accurate identification and consistent monitoring are the foundations of effective pest management.",
            "Care → Health provides the practical place to record affected trees, observations and follow-up actions."
        ],
        bullets: [],
        callouts: [
            TreeHealthCallout(
                id: "observe-first",
                title: "Observe first. Identify correctly. Respond proportionately.",
                body: "Early detection, accurate identification and consistent monitoring are the foundations of effective pest management."
            )
        ]
    )

    private static let sources = TreeHealthSection(
        id: "sources",
        heading: "Sources",
        paragraphs: [
            "The biology in this lesson follows published guidance from the University of California Statewide Integrated Pest Management Program and the Royal Horticultural Society. Photographs are separate assets. Each caption names the organism shown and the licence. A photograph illustrates a group. It is not a diagnosis for a tree in the collection."
        ],
        bullets: [
            "UC IPM Pest Notes: Aphids; Scales; Spider Mites; Mealybugs. ipm.ucanr.edu",
            "RHS Advice: Aphids; Scale insects; Glasshouse red spider mite; Mealybug; Thrips. rhs.org.uk",
            "Photographs: pest_aphids, pest_scale_insects, pest_spider_mites, pest_mealybugs, pest_thrips, pest_caterpillars."
        ],
        callouts: []
    )
}
