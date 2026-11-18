import Testing
import PrivraMatching

struct MatcherTests {
    @Test func oldVersionYieldsTheFixtureFindingAndACurrentVersionYieldsNone() {
        let catalog = [
            CatalogEntry(
                id: "fixture-old-build",
                bundleId: "com.example.browser",
                affectedBelow: "120.0.6099.109",
                rating: "serious",
                ratingBasis: "This fixture range is not a published advisory.",
                source: "fixture://catalog/old-build"
            )
        ]

        let old = VulnerabilityMatcher.match(
            installed: [InstalledApp(bundleId: "com.example.browser", version: "120.0.6099.71")],
            catalog: catalog
        )
        #expect(old.count == 1)
        #expect(old[0].entryId == "fixture-old-build")
        #expect(old[0].bundleId == "com.example.browser")
        #expect(old[0].installedVersion == "120.0.6099.71")
        #expect(old[0].rating == "serious")
        #expect(old[0].source == "fixture://catalog/old-build")

        let current = VulnerabilityMatcher.match(
            installed: [InstalledApp(bundleId: "com.example.browser", version: "120.0.6099.109")],
            catalog: catalog
        )
        #expect(current.isEmpty)

        let newer = VulnerabilityMatcher.match(
            installed: [InstalledApp(bundleId: "com.example.browser", version: "121.0")],
            catalog: catalog
        )
        #expect(newer.isEmpty)
    }

    @Test func anUnknownAppOrAnUnorderedVersionYieldsNothing() {
        let catalog = [
            CatalogEntry(
                id: "fixture-old-build",
                bundleId: "com.example.browser",
                affectedBelow: "2.0",
                rating: "routine",
                ratingBasis: "This fixture range is not a published advisory.",
                source: "fixture://catalog/old-build"
            )
        ]
        let unknown = VulnerabilityMatcher.match(
            installed: [InstalledApp(bundleId: "com.example.other", version: "1.0")],
            catalog: catalog
        )
        #expect(unknown.isEmpty)

        let unordered = VulnerabilityMatcher.match(
            installed: [InstalledApp(bundleId: "com.example.browser", version: "1.0-beta")],
            catalog: catalog
        )
        #expect(unordered.isEmpty)

        let padded = VulnerabilityMatcher.match(
            installed: [InstalledApp(bundleId: "com.example.browser", version: "01")],
            catalog: catalog
        )
        #expect(padded.isEmpty)
    }
}
