import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct BoulderFilterMemoryTests {
    private let defaults = UserDefaults(suiteName: "BoulderFilterMemoryTests-\(UUID().uuidString)")!
    private let wall = UUID()
    private let user = UUID()

    private var memory: BoulderFilterMemory {
        BoulderFilterMemory(defaults: defaults)
    }

    @Test func sortGradesAndFiltersComeBackButNotTheSearch() {
        var chosen = BoulderFilter()
        chosen.sort = .gradeDescending
        chosen.gradeMin = "6A"
        chosen.done = true
        chosen.needsReview = true
        chosen.search = "crimp"
        memory.remember(chosen, wall: wall, user: user)

        var restored = BoulderFilter()
        memory.restore(into: &restored, wall: wall, user: user)
        #expect(restored.sort == .gradeDescending)
        #expect(restored.gradeMin == "6A")
        #expect(restored.done && restored.needsReview)
        #expect(restored.search.isEmpty)
    }

    @Test func keptPerWallAndPerAccount() {
        var chosen = BoulderFilter()
        chosen.favourites = true
        memory.remember(chosen, wall: wall, user: user)

        var otherWall = BoulderFilter()
        memory.restore(into: &otherWall, wall: UUID(), user: user)
        var otherUser = BoulderFilter()
        memory.restore(into: &otherUser, wall: wall, user: UUID())
        #expect(otherWall == BoulderFilter())
        #expect(otherUser == BoulderFilter())
    }

    @Test func backToTheDefaultsForgetsTheWall() {
        var chosen = BoulderFilter()
        chosen.attempted = true
        memory.remember(chosen, wall: wall, user: user)
        memory.remember(BoulderFilter(), wall: wall, user: user)

        var restored = BoulderFilter()
        restored.attempted = true
        memory.restore(into: &restored, wall: wall, user: user)
        #expect(restored.attempted)
        #expect(defaults.data(forKey: BoulderFilterMemory.key).map { $0.count < 10 } == true)
    }

    @Test func onlyTheTwelveWallsUsedLastAreKept() {
        var chosen = BoulderFilter()
        chosen.sort = .oldest
        let walls = (0..<13).map { _ in UUID() }
        walls.forEach { memory.remember(chosen, wall: $0, user: user) }

        var first = BoulderFilter()
        memory.restore(into: &first, wall: walls[0], user: user)
        var last = BoulderFilter()
        memory.restore(into: &last, wall: walls[12], user: user)
        #expect(first.sort == .newest)
        #expect(last.sort == .oldest)
    }

    @Test func theWallModelReadsThemOnceTheReaderIsKnown() {
        var chosen = BoulderFilter()
        chosen.sort = .rating
        memory.remember(chosen, wall: wall, user: user)

        let model = WallViewModel(wallId: wall)
        model.filterMemory = memory
        model.filter.search = "slab"
        model.readerId = user
        #expect(model.filter.sort == .rating)
        #expect(model.filter.search == "slab")

        model.filter.sort = .oldest
        var restored = BoulderFilter()
        memory.restore(into: &restored, wall: wall, user: user)
        #expect(restored.sort == .oldest)
    }
}
