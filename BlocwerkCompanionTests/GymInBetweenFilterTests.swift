import Foundation
import Testing
@testable import Blocwerk

/// A grade in between two others in a gym's filters: offered and found as both its neighbours.
struct GymInBetweenFilterTests {
    @Test func aGradeInBetweenIsOfferedAsBothItsNeighbours() {
        #expect(GymMapFilter.grades(of: ["6A/6A+"], usesFont: true) == ["6A", "6A+"])
        #expect(GymMapFilter.grades(of: ["6A/6A+", nil], usesFont: false) == ["V2", "V3"])
    }

    @Test(arguments: [("6A", true), ("6A+", true), ("6B", false), ("5+", false)])
    func itIsFoundByEitherNeighbourAlone(bound: String, found: Bool) {
        let filter = GymMapFilter(from: bound, to: bound)

        #expect(filter.matches(color: nil, grade: "6A/6A+", usesFont: true) == found)
    }

    @Test func aRangeThatEndsAtTheEasierOneTakesIt() {
        #expect(GymMapFilter(to: "6A").matches(color: nil, grade: "6A/6A+", usesFont: true))
        #expect(GymMapFilter(from: "6A+").matches(color: nil, grade: "6A/6A+", usesFont: true))
        #expect(!GymMapFilter(from: "6B").matches(color: nil, grade: nil, usesFont: true))
    }

    @Test func aSectionsListOffersAndFindsItByEitherNeighbour() {
        let between = SectionBoulder(
            id: UUID(), name: "between", grade: "6A/6A+", holdColor: nil, setOn: nil, rule: nil, isTakenDown: false,
            myBest: nil, tags: nil)

        #expect(SectionFilter.grades(of: [between], usesFont: true) == ["6A", "6A+"])
        #expect(SectionFilter(from: "6A", to: "6A").matches(in: [between], usesFont: true) == [between])
        #expect(SectionFilter(from: "6A+").matches(in: [between], usesFont: true) == [between])
        #expect(SectionFilter(from: "6B").matches(in: [between], usesFont: true).isEmpty)
    }
}
