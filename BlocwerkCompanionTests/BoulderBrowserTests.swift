import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct BoulderBrowserTests {
    @Test func aGripIsInferredOnlyWhenTheHoldsAgree() {
        let crimp = BoulderHoldTypeFlags.grip(ofHand: "Crimp")
        let jug = BoulderHoldTypeFlags.grip(ofHand: "jug")
        #expect(crimp == 2 && jug == 1 && BoulderHoldTypeFlags.grip(ofHand: nil) == 0)
        #expect(BoulderFacetIndex.inferred([crimp, crimp, jug]) == crimp)
        // A tie tells nothing, nor do fewer than half typed holds.
        #expect(BoulderFacetIndex.inferred([crimp, jug]) == 0)
        #expect(BoulderFacetIndex.inferred([crimp, 0, 0]) == 0)
        #expect(BoulderFacetIndex.inferred([crimp, 0]) == crimp)
        #expect(BoulderFacetIndex.inferred([]) == 0)
    }

    @Test func namesMatchLabelsAndSlugs() {
        #expect(BoulderHoldTypeFlags.value(of: ["Heel hook", "toe-hook"]) == 96)
        #expect(BoulderHoldTypeFlags.value(of: ["HeelHook", "Unknown"]) == 32)
    }

    @Test func theWallsFamiliesFillTheCardsAndNarrowTheList() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = WallViewModel(wallId: WallFixtureIDs.wide)
        model.show(wall)
        let counts = model.browseCounts
        // All counts the active families, the rows the unnarrowed list shows.
        #expect(counts.all == model.list.active.count)
        #expect(counts.withStyles <= counts.all && counts.withHoldTypes <= counts.all)
        let styleCounts = BoulderStyleFlags.all.map { counts.count(of: .style($0)) }
        #expect(styleCounts.allSatisfy { $0 <= counts.withStyles })
        // A style card narrows the list to its families.
        if let used = BoulderStyleFlags.all.first(where: { counts.count(of: .style($0)) > 0 }) {
            model.browse = .list(.style(used))
            #expect(model.filter.scope == .style(used))
            #expect(model.list.active.count == counts.count(of: .style(used)))
        }
        model.browse = .list(.all)
        #expect(model.list.active.count == counts.all)
    }

    @Test func holdTypesAreSetOrReadFromTheGrippedHoldsAsOnTheWeb() async throws {
        let wallId = try #require(UUID(uuidString: "87f02ab8-0c0e-4d3a-aaf5-5e2f82b3eb32"))
        let wall = try await FixtureWallDataSource().wall(wallId)
        let model = WallViewModel(wallId: wallId)
        model.show(wall)
        let counts = model.browseCounts
        func type(_ label: String) throws -> BoulderScope {
            .holdType(try #require(BoulderHoldTypeFlags.all.first { $0.label == label }))
        }
        // Crimpy (crimp, crimp, jug) and Family base through its variant (crimp, crimp); Tie is a tie, Mostly blank
        // has too few typed holds; Jug set has its types set.
        let (crimp, jug, heel, pinch) = (try type("Crimp"), try type("Jug"), try type("Heel hook"), try type("Pinch"))
        #expect(counts.count(of: crimp) == 2)
        #expect(counts.count(of: jug) == 1 && counts.count(of: heel) == 1)
        #expect(counts.count(of: pinch) == 0 && counts.withHoldTypes == 3)
        #expect(counts.withStyles == 1)
    }

    @Test func eachLevelGoesBackOneStep() throws {
        let crimp = try #require(BoulderHoldTypeFlags.all.first { $0.label == "Crimp" })
        #expect(BoulderBrowse.list(.holdType(crimp)).up == .holdTypes)
        #expect(BoulderBrowse.holdTypes.up == .landing)
        #expect(BoulderBrowse.list(.favorites).up == .landing)
        #expect(BoulderBrowse.landing.up == nil)
        #expect(BoulderBrowse.list(.holdType(crimp)).title == "Crimp")
    }
}
