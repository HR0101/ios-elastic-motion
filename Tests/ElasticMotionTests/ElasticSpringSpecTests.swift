import Testing
@testable import ElasticMotionCore

@Suite("ElasticSpringSpec and ElasticSpringPair Tests")
struct ElasticSpringSpecTests {
    private static let allPresets: [(name: String, spec: ElasticSpringSpec)] = [
        ("elasticArchOpen", .elasticArchOpen),
        ("liquidOpen", .liquidOpen),
        ("liquidClose", .liquidClose),
        ("iconSpin", .iconSpin),
        ("pillExpand", .pillExpand),
        ("squishPress", .squishPress),
        ("squishRelease", .squishRelease),
        ("elasticTab", .elasticTab),
        ("elasticTabFast", .elasticTabFast),
        ("elasticTabSlow", .elasticTabSlow),
        ("jellyPop", .jellyPop),
        ("rubberSnap", .rubberSnap),
        ("sparkleBurst", .sparkleBurst),
        ("toastOpen", .toastOpen),
        ("toastClose", .toastClose)
    ]

    @Test("All spring presets have positive response and valid dampingFraction in (0, 1]")
    func allPresetsHaveValidPhysicsBounds() {
        for preset in Self.allPresets {
            #expect(
                preset.spec.response.isFinite && preset.spec.response > 0,
                "Preset \(preset.name) must have finite response > 0"
            )
            #expect(
                preset.spec.dampingFraction.isFinite
                    && preset.spec.dampingFraction > 0
                    && preset.spec.dampingFraction <= 1.0,
                "Preset \(preset.name) must have dampingFraction in (0, 1]"
            )
        }
    }

    @Test("All spring pairs expose valid open and close specs")
    func allSpringPairsHaveValidBounds() {
        let pairs: [(name: String, pair: ElasticSpringPair)] = [
            ("liquid", .liquid),
            ("toast", .toast),
            ("squish", .squish)
        ]

        for entry in pairs {
            #expect(entry.pair.open.response.isFinite && entry.pair.open.response > 0)
            #expect(entry.pair.open.dampingFraction > 0 && entry.pair.open.dampingFraction <= 1.0)
            #expect(entry.pair.close.response.isFinite && entry.pair.close.response > 0)
            #expect(entry.pair.close.dampingFraction > 0 && entry.pair.close.dampingFraction <= 1.0)
        }
    }

    @Test("Enforces asymmetric damping invariants across pairs and speed variants")
    func asymmetricDampingAndResponseInvariants() {
        #expect(ElasticSpringPair.liquid.open.dampingFraction < ElasticSpringPair.liquid.close.dampingFraction)
        #expect(ElasticSpringSpec.liquidOpen.dampingFraction < ElasticSpringSpec.liquidClose.dampingFraction)

        #expect(ElasticSpringPair.toast.open.dampingFraction < ElasticSpringPair.toast.close.dampingFraction)
        #expect(ElasticSpringSpec.toastOpen.dampingFraction < ElasticSpringSpec.toastClose.dampingFraction)

        #expect(ElasticSpringSpec.elasticTabFast.response < ElasticSpringSpec.elasticTabSlow.response)
    }
}
