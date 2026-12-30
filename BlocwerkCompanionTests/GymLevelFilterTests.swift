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

    private let boulders = [boulder(hard), boulder(easy), boulder(middle), boulder(easy), boulder(nil)]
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
        #expect(map.matches(color: "red", grade: "3", usesFont: true, level: Self.hard, levels: values))
        #expect(!map.matches(color: "red", grade: "8A", usesFont: true, level: Self.easy, levels: values))
        #expect(!map.matches(color: "red", grade: "8A", usesFont: true, level: nil, levels: values))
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
