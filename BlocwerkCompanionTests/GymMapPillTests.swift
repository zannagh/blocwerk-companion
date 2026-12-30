import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// A section's pill on the map: its versions, where it finds room, and how it fades.
@MainActor
struct GymMapPillTests {
    private let square = [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 10, y: 10), CGPoint(x: 0, y: 10)]

    /// Each letter is as wide as half its size.
    private func words(_ scale: CGFloat) -> GymMapWords {
        GymMapWords(viewport: GymMapViewport(scale: scale, x: 0, y: 0)) { CGFloat($0.text.count) * $0.size / 2 }
    }

    private func place(_ name: String, count: String? = "3", scale: CGFloat, taken: [CGRect] = []) -> GymMapWord? {
        var taken = taken
        return words(scale).place(GymMapWords.versions(name: name, count: count), inside: square, taken: &taken)
    }

    /// Another section stands beside its thin one: there the name goes without its number.
    @Test func aNameWithItsNumberEntersNoOtherSection() throws {
        let strip = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 10), CGPoint(x: 0, y: 10)]
        let near = [CGPoint(x: 21, y: 0), CGPoint(x: 220, y: 0), CGPoint(x: 220, y: 200), CGPoint(x: 21, y: 200)]
        var finder = words(20)
        finder.canvas = CGRect(x: 0, y: 0, width: 220, height: 200)
        let versions = GymMapWords.versions(name: "Cave", count: "3")
        var free: [CGRect] = []
        var taken: [CGRect] = []
        #expect(try #require(finder.place(versions, inside: strip, taken: &free)).lines.map(\.text) == ["Cave", "3"])
        #expect(try #require(finder.place(versions, inside: strip, others: [near], taken: &taken)).lines.map(\.text) == ["Cave"])
    }

    @Test func aBoxMeetsAShapeItOnlyTouchesInPart() {
        let ring = square.map { CGPoint(x: $0.x * 10, y: $0.y * 10) }
        #expect(GymMapGeometry.meets(ring, CGRect(x: 90, y: 40, width: 50, height: 10)))
        #expect(GymMapGeometry.meets(ring, CGRect(x: 40, y: 40, width: 10, height: 10)), "a box wholly inside")
        #expect(GymMapGeometry.meets(ring, CGRect(x: -20, y: -20, width: 200, height: 200)), "a shape wholly inside")
        #expect(!GymMapGeometry.meets(ring, CGRect(x: 110, y: 40, width: 50, height: 10)))
    }

    @Test func theVersionsAreTriedFromTheBiggestToTheNumberAlone() {
        let texts = { (versions: [[GymMapText]]) in versions.map { $0.map(\.text) } }
        let two = GymMapWords.versions(name: "Training board", count: "3/5")
        #expect(texts(two) == [
            ["Training board", "3/5"], ["Training", "board", "3/5"], ["Training board"], ["Training", "board"],
            ["Training board"], ["Training", "board"], ["3/5"],
        ])
        #expect(two.map { $0[0].size } == [14, 14, 14, 14, 11, 11, 12])
        #expect(two[0].map(\.group) == ["name", "count"] && two[6][0].group == "count")
        #expect(texts(GymMapWords.versions(name: "Cave", count: "3")) == [["Cave", "3"], ["Cave"], ["Cave"], ["3"]])
        #expect(texts(GymMapWords.versions(name: "Cave", count: nil)) == [["Cave"], ["Cave"]])
        #expect(GymMapWords.versions(name: "", count: nil).isEmpty)
    }

    @Test(arguments: [(8, 1.0), (12, 1.0), (16, 0.5), (20, 0.0), (24, 0.0)] as [(CGFloat, CGFloat)])
    func thePillsFadeBetweenTwelveAndTwentyPointsPerUnitOnASmallWholeFloor(scale: CGFloat, alpha: CGFloat) {
        #expect(GymMapWords.alpha(scale: scale, whole: 8) == alpha)
    }

    /// A whole floor that fits at 25 points per unit (a small floor, or an iPad): full there, gone at 1.8 times that.
    @Test(arguments: [(25, 1.0), (28.75, 1.0), (36.875, 0.5), (45, 0.0), (60, 0.0)] as [(CGFloat, CGFloat)])
    func thePillsFadeRelativeToTheWholeFloor(scale: CGFloat, alpha: CGFloat) {
        #expect(abs(GymMapWords.alpha(scale: scale, whole: 25) - alpha) < 0.001)
    }

    @Test func theBiggestVersionStandsInsideWhereItFitsElseOverTheEdge() throws {
        let inside = try #require(place("Cave", scale: 20))
        #expect(inside.lines.map(\.text) == ["Cave", "3"] && !inside.isLoose && inside.groups.map(\.isPill) == [true, true])
        let narrow = try #require(place("Cave", scale: 4))
        #expect(narrow.lines.map(\.text) == ["Cave", "3"] && narrow.isLoose && narrow.ring == nil)
    }

    @Test func aSmallerVersionTakesTheRoomThatIsLeft() throws {
        // Free: the top left corner only, 60 wide and 29 high; then 30 wide.
        let corner = [CGRect(x: 60, y: -100, width: 400, height: 400), CGRect(x: -100, y: 29, width: 400, height: 400)]
        #expect(try #require(place("Cave", scale: 20, taken: corner)).lines.map(\.size) == [11])
        let tight = [CGRect(x: 30, y: -100, width: 400, height: 400), CGRect(x: -100, y: 29, width: 400, height: 400)]
        #expect(try #require(place("Cave", scale: 20, taken: tight)).lines.map(\.text) == ["3"])
        #expect(try #require(place("Cave", count: nil, scale: 20, taken: corner)).lines.map(\.size) == [11])
    }

    @Test func aPillOverTheEdgeStaysOnTheCanvas() {
        var finder = words(20)
        finder.canvas = CGRect(x: 0, y: 0, width: 200, height: 200)
        var taken: [CGRect] = []
        let name = "Comp wall on the far side of the training area"
        let word = finder.place(GymMapWords.versions(name: name, count: "3"), inside: square, taken: &taken)
        #expect(word.map { finder.canvas!.contains($0.box(in: finder.viewport)) } == true)
        #expect(word?.lines.map(\.text) != [name, "3"], "the one-line name is wider than the canvas")
    }

    @Test func aPillAtTheFloorsEdgeMovesInAndASectionOffTheScreenPullsNoneIn() throws {
        // 20 wide on the screen, at the floor's left edge; "Cave" is wider.
        let strip = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 10), CGPoint(x: 0, y: 10)]
        let floor = [CGPoint(x: 0, y: 0), CGPoint(x: 20, y: 0), CGPoint(x: 20, y: 20), CGPoint(x: 0, y: 20)]
        let picture = GymMapPicture(floorId: GymMapSamples.ground, outline: floor, walls: [], labels: [], patches: [], dots: [])
        var finder = words(20)
        let frame = GymMapWords.frame(of: picture, in: CGSize(width: 390, height: 600), at: finder.viewport)
        #expect(frame == CGRect(x: 0, y: 0, width: 390, height: 403))
        finder.canvas = frame
        var taken: [CGRect] = []
        let word = try #require(finder.place(GymMapWords.versions(name: "Cave", count: "3"), inside: strip, taken: &taken))
        #expect(word.lines.map(\.text) == ["Cave", "3"] && abs(word.box(in: finder.viewport).minX) < 0.02)
        finder.canvas = CGRect(x: 100, y: 0, width: 290, height: 403)
        taken = []
        #expect(finder.place(GymMapWords.versions(name: "Cave", count: "3"), inside: strip, taken: &taken) == nil)
    }

    @Test func aSectionWithoutRoomHasNoPill() {
        let all = [CGRect(x: -1000, y: -1000, width: 3000, height: 3000)]
        #expect(place("Cave", scale: 20, taken: all) == nil)
    }

    @Test func aPillIsNotOverAnotherNorOverALabelsWall() throws {
        let first = try #require(place("Cave", scale: 20))
        var taken = [first.box(in: GymMapViewport(scale: 20, x: 0, y: 0))]
        let second = try #require(words(20).place(GymMapWords.versions(name: "Slab", count: "1"), inside: square, taken: &taken))
        #expect(!first.box(in: GymMapViewport(scale: 20, x: 0, y: 0)).intersects(second.box(in: GymMapViewport(scale: 20, x: 0, y: 0))))
        let label = GymMapLabel(id: GymMapSamples.id("b001"), text: "Bar", x: 5, y: 5)
        let picture = { (walls: [GymMapWall]) in
            GymMapPicture(floorId: GymMapSamples.ground, outline: nil, walls: walls, labels: [label], patches: [], dots: [])
        }
        #expect(words(20).search(picture([]), taken: []).count == 1)
        #expect(words(20).search(picture([]), taken: [CGRect(x: 90, y: 90, width: 26, height: 26)]).isEmpty)
        let wall = GymMapWall(id: GymMapSamples.id("b003"), points: [GymMapPoint(x: 0, y: 5), GymMapPoint(x: 10, y: 5)])
        #expect(words(20).search(picture([wall]), taken: []).isEmpty, "a wall runs through a label")
    }

    @Test func aPillGoesWithTheMapWhileItStillFitsAndIsNotSearchedOnceGone() {
        let patch = GymMapPatch(id: GymMapSamples.cave, name: "Cave", points: square, age: .fresh, count: "3")
        let picture = GymMapPicture(floorId: GymMapSamples.ground, outline: nil, walls: [], labels: [], patches: [patch], dots: [])
        let found = words(20).search(picture, taken: [])
        #expect(found.count == 1 && found[0].fades)
        #expect(words(30).stillFitting(found, in: picture, taken: []) == found)
        #expect(words(2).stillFitting(found, in: picture, taken: []).isEmpty)
        #expect(words(20).search(picture, taken: [], isNamed: false).isEmpty)
    }

    @Test func anOpenSectionHasItsOwnNameInFullAndNoOtherShows() {
        let far = square.map { CGPoint(x: $0.x + 12, y: $0.y) }
        let patches = [
            GymMapPatch(id: GymMapSamples.cave, name: "Cave", points: square, age: .fresh, count: "3"),
            GymMapPatch(id: GymMapSamples.slab, name: "Slab", points: far, age: .fresh, count: "1"),
        ]
        var picture = GymMapPicture(floorId: GymMapSamples.ground, outline: nil, walls: [], labels: [], patches: patches, dots: [])
        picture.wholeScale = 10
        #expect(words(10).search(picture, taken: []).count == 2)
        #expect(GymMapWords.alpha(of: picture, scale: 16) == 0.5 && GymMapWords.alpha(of: picture, scale: 24) == 0)
        picture.open = GymMapSamples.cave
        for scale in [10, 16, 24] as [CGFloat] {
            #expect(GymMapWords.alpha(of: picture, scale: scale) == 1)
            #expect(words(scale).search(picture, taken: []).map { $0.lines.map(\.text) } == [["Cave", "3"]])
        }
        #expect(words(20).search(picture, taken: [CGRect(x: -500, y: -500, width: 2000, height: 2000)]).isEmpty, "over its dots")
        // A section on another floor is not open here, and the section page's map keeps every name.
        picture.open = GymMapSamples.board
        #expect(words(10).search(picture, taken: []).count == 2 && GymMapWords.alpha(of: picture, scale: 24) == 0)
        (picture.open, picture.cutsNames) = (GymMapSamples.cave, true)
        #expect(words(10).search(picture, taken: []).count == 2)
    }

    @Test func aTinyDotMayBeCoveredATappableOneMayNot() {
        let dot = GymMapDot(id: GymMapSamples.id("d001"), sectionId: GymMapSamples.cave, at: CGPoint(x: 5, y: 5), colors: ["red"], grade: nil)
        let picture = GymMapPicture(floorId: GymMapSamples.ground, outline: nil, walls: [], labels: [], patches: [], dots: [dot])
        let painter = { (scale: CGFloat) in GymMapPainter(picture: picture, viewport: GymMapViewport(scale: scale, x: 0, y: 0)) }
        #expect(painter(10).keptClear().isEmpty, "a dot that cannot be tapped is under the pill")
        let large = painter(21).keptClear()
        #expect(large == [CGRect(x: 105 - 13, y: 105 - 13, width: 26, height: 26)])
        #expect(place("Cave", scale: 21, taken: large)?.box(in: GymMapViewport(scale: 21, x: 0, y: 0)).intersects(large[0]) == false)
    }
}
