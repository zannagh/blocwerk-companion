import CoreGraphics
import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A gym's map as it is read, what of it shows, and what is let go of when it is read again.
@MainActor
struct GymMapModelTests {
    private typealias Samples = GymMapSamples

    /// The answers in turn; the last one stays.
    private func model(_ answers: (Int, String)...) -> GymMapModel {
        let left = Mutex(answers)
        let (session, base) = StubURLProtocol.session { _ in
            let (status, text) = left.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
            return (status, Data(text.utf8))
        }
        return GymMapModel(gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
    }

    private func loaded() async -> GymMapModel {
        let model = model((200, Samples.json))
        model.sections = Samples.sections
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
        return model
    }

    @Test func thePathIsTheGyms() {
        #expect(GymPaths.map(Samples.gym) == "\(GymPaths.gym(Samples.gym))/map")
    }

    @Test func withoutAMapThePageIsAsBefore() async {
        for answer in [(200, #"{"map":null,"boulders":[]}"#), (404, ""), (200, #"{"map":{"floors":[]},"boulders":[]}"#)] {
            let model = model(answer)
            await model.load()
            #expect(model.hasRead && !model.isShown && !model.failed)
        }
        let failing = model((500, ""))
        await failing.load()
        #expect(failing.hasRead && !failing.isShown && failing.failed)
    }

    @Test func aFailedSecondReadKeepsTheMapAndSaysSo() async {
        let model = model((200, Samples.json), (500, ""))
        model.sections = Samples.sections
        await model.load()
        await model.load()
        #expect(model.isShown && model.failed)
    }

    @Test func itIsJoinedWithTheGymsSections() async {
        let model = await loaded()
        #expect(model.floor?.name == "Ground" && model.onFloor.map(\.name) == ["Cave"], "a closed section is not shown")
        #expect(model.offMap.map(\.name) == ["Board"])
        #expect(model.picture(today: Samples.today)?.patches.map(\.name) == ["Cave"])
        #expect(model.heading.detail == "1 section on this floor")
        model.showFloor(Samples.up)
        #expect(model.isListed && model.onFloor.map(\.name) == ["Slab"], "nothing is drawn there")
    }

    @Test func theLatestSetComesFirst() async {
        let model = await loaded()
        model.sections = [Samples.section(Samples.board, "b"), Samples.section(Samples.id("e009"), "A"),
                          Samples.section(Samples.id("e008"), "New", daysAgo: 1)]
        #expect(model.offMap.map(\.name) == ["New", "A", "b"])
    }

    @Test func onlyABoulderInsideItsSectionHasADot() async throws {
        let model = await loaded()
        let floor = try #require(model.floor)
        let dots = model.dots(of: floor)
        #expect(dots.map(\.id) == [Samples.id("d001")] && dots.first?.grade == "6A")
    }

    @Test func aTapMeansTheDotThenTheSectionThenNothing() async {
        let model = await loaded()
        let on = { (x: CGFloat, y: CGFloat) in model.tap(model.viewport.screen(CGPoint(x: x, y: y)), today: Samples.today)?.id }
        #expect(on(2, 2) == nil && model.openId == Samples.cave, "no dot shows before its section is open")
        #expect(model.level == .half && model.isAway)
        #expect(on(2, 2) == nil && model.tappedId == Samples.id("d001") && model.openId == Samples.cave, "a dot opens its boulder in the panel")
        #expect(on(8, 8) == nil && model.openId == Samples.cave && model.tappedId == nil)
        #expect(on(15, 5) == nil && model.openId == nil, "a closed section is no section")
        #expect(model.level == .low && !model.isAway)
    }

    @Test func theFilterOffersWhatHangsAndNarrowsTheMap() async throws {
        let model = await loaded()
        #expect(model.colors == ["red", "blue", "several"].sorted { a, b in
            SectionColor.keys.firstIndex(of: a)! < SectionColor.keys.firstIndex(of: b)!
        })
        #expect(model.grades == ["6A", "6B", "7A"])
        model.narrow(GymMapFilter(colors: ["blue"]))
        let floor = try #require(model.floor)
        #expect(model.matching == 1 && model.matching(on: floor) == 0)
        #expect(model.picture(today: Samples.today)?.patches.first?.isPale == true)
        #expect(model.meta(Samples.sections[1], today: Samples.today) == "0 of 3 boulders · Set 9 days ago")
        #expect(model.heading.title == "0 boulders here match" && model.heading.detail == "Blue")
    }

    @Test func whatIsGoneIsLetGoOf() async {
        let model = await loaded()
        model.open(Samples.cave)
        model.narrow(GymMapFilter(colors: ["red", "blue"], from: "6A"))
        let view = model.viewport
        model.sections = Samples.sections
        #expect(model.openId == Samples.cave && model.viewport == view, "the same again changes nothing")
        model.sections = [Samples.sections[2]]
        #expect(model.openId == nil && model.level == .low)
        #expect(model.filter == GymMapFilter(colors: ["blue"]))
    }

    @Test func aRangeOfTheOtherScaleIsLetGo() async {
        let model = await loaded()
        model.narrow(GymMapFilter(colors: ["red"], from: "6A"))
        model.usesFont = false
        #expect(model.filter == GymMapFilter(colors: ["red"]) && model.grades.allSatisfy { $0.hasPrefix("V") })
    }

    @Test func aTallerHeadMakesRoomUnlessTheViewWasMoved() async {
        let model = await loaded()
        let whole = model.viewport
        model.headHeight = 200
        #expect(model.viewport == whole, "no panel is up")
        model.headHeight = 74
        model.toggleFiltering()
        let before = model.viewport
        #expect(before.scale < whole.scale)
        model.headHeight = 300
        #expect(model.viewport == before, "it fits in the panel's half: the map keeps its room")
        model.headHeight = 400
        #expect(model.viewport.scale < before.scale)
        // The whole floor stands in the middle of the free part and is not dragged; zoomed in, a drag moves it.
        model.zoom(by: 1.5, around: CGPoint(x: 100, y: 200))
        model.pan(by: CGSize(width: 30, height: 0))
        let moved = model.viewport
        model.headHeight = 90
        #expect(model.viewport == moved)
    }
}
