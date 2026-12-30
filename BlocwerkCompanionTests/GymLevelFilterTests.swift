import Foundation
import Testing
@testable import Blocwerk

/// The filters of a gym with its own grades: the levels that hang there, the easiest first, and what a kept one reads as.
struct GymLevelFilterTests {
    private static let easy = level("Yellow", from: "4")
    private static let middle = level("Blue", from: "5+")
    private static let hard = level("Red", from: "6B+")

    private static func level(_ name: String, from: String) -> BoulderLevel {
        BoulderLevel(id: UUID(), name: name, from: from, to: nil, exact: false)
    }

    private static func boulder(_ level: BoulderLevel?, grade: String = "6A") -> SectionBoulder {
        var boulder = SectionBoulder(
            id: UUID(), name: "Red", grade: grade, holdColor: "red", setOn: nil, rule: nil, isTakenDown: false, myBest: nil)
        boulder.level = level
        return boulder
    }

    private let boulders = [Self.hard, Self.easy, Self.middle, Self.easy, nil].map { Self.boulder($0) }
    private var scale: [String: Int] { LevelFilter.scale([Self.easy, Self.middle, Self.hard]) }
    private var values: [String] { [Self.easy, Self.middle, Self.hard].map(LevelFilter.value) }

    @Test func theLevelsThereAreOfferedOnceTheEasiestFirst() {
        #expect(SectionFilter.grades(of: boulders, usesFont: true) == values)
        #expect(LevelFilter.there(boulders.map(\.level)).map(\.name) == ["Yellow", "Blue", "Red"])
    }

    @Test func aRangeOfLevelsGoesByTheLevelNotByTheGrade() {
        let filter = SectionFilter(from: values[1], to: values[2])
        let shown = filter.matches(in: boulders, usesFont: true)
        #expect(shown.compactMap(\.level?.name) == ["Red", "Blue"])
        let map = GymMapFilter(from: values[1])
        #expect(map.matches(color: "red", grade: "3", usesFont: true, level: Self.hard, levels: scale))
        #expect(!map.matches(color: "red", grade: "8A", usesFont: true, level: Self.easy, levels: scale))
        #expect(!map.matches(color: "red", grade: "8A", usesFont: true, level: nil, levels: scale))
    }

    @Test func aBoundAboveOrBelowWhatIsThereShowsNothing() {
        let easyOnes = [Self.boulder(Self.easy), Self.boulder(Self.middle)]
        #expect(SectionFilter(from: values[2]).matches(in: easyOnes, usesFont: true).isEmpty)
        let hardOnes = [Self.boulder(Self.hard), Self.boulder(Self.middle)]
        #expect(SectionFilter(to: values[0]).matches(in: hardOnes, usesFont: true).isEmpty)
        // On the map the section's own levels do not say where the bound lies.
        let here = LevelFilter.scale([Self.easy, Self.middle])
        #expect(!GymMapFilter(from: values[2]).matches(color: "red", grade: "4", usesFont: true, level: Self.easy, levels: here))
        #expect(!GymMapFilter(to: values[2]).matches(color: "red", grade: "4", usesFont: true, level: Self.easy, levels: here))
        // With the gym's levels in the scale it is compared by its place.
        #expect(!GymMapFilter(from: values[2]).matches(color: "red", grade: "4", usesFont: true, level: Self.easy, levels: scale))
        #expect(GymMapFilter(to: values[2]).matches(color: "red", grade: "4", usesFont: true, level: Self.easy, levels: scale))
    }

    @Test func aBoundNothingHasIsNotReadOutAsItsId() {
        #expect(GymMapFilter(from: values[2]).words(names: LevelFilter.names([Self.easy])) == "a level that is gone and up")
    }

    @Test func twoLevelsOfOneNameAreOne() {
        let retired = Self.level("Red", from: "6B+")
        let levels = LevelFilter.there([Self.easy, Self.hard, retired])
        #expect(LevelFilter.offered(levels).map(\.name) == ["Yellow", "Red"])
        let both = [Self.boulder(Self.hard), Self.boulder(retired), Self.boulder(Self.easy)]
        #expect(SectionFilter.grades(of: both, usesFont: true).count == 2)
        for level in [Self.hard, retired] {
            let filter = SectionFilter(from: LevelFilter.value(level))
            #expect(filter.matches(in: both, usesFont: true).count == 2)
        }
    }

    @Test func aRangeOfLevelsStaysWhenTheScaleChanges() {
        #expect(LevelFilter.kept(values[0]) == values[0])
        #expect(LevelFilter.kept("6A") == nil && LevelFilter.kept(nil) == nil)
    }

    @Test func theKeptFilterAsksForLevels() {
        #expect(GymPaths.mapFilter(UUID()).hasSuffix("/map-filter?levels=true"))
    }

    @Test func theSentenceNamesTheLevels() {
        let names = LevelFilter.names([Self.easy, Self.hard])
        #expect(GymMapFilter(from: values[0]).words(names: names) == "Level Yellow and up")
        #expect(GymMapFilter(to: values[2]).words(names: names) == "up to level Red")
        #expect(GymMapFilter(from: values[0], to: values[2]).words(names: names) == "Level Yellow to Red")
    }

    @Test func aKeptLevelReadsWhateverItsCase() {
        let kept = GymMapFilter(GymFilterMemory(from: "level:" + Self.easy.id.uuidString.uppercased(), to: "6A"))
        #expect(kept.from == values[0] && kept.to == "6A")
    }

    @Test func aBoundThatNoLongerHangsIsDropped() {
        var filter = SectionFilter(from: "6A", to: values[2])
        filter.dropGone(from: boulders)
        #expect(filter.from == nil && filter.to == values[2])
    }
}
