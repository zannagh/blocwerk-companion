import CoreGraphics
import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A section's piece of the map: when it shows, its dots, what has no place and how it is zoomed.
@MainActor
struct SectionMapTests {
    private typealias Samples = GymMapSamples

    /// The answers in turn; the last one stays.
    private func model(
        _ answers: [(Int, String)] = [(200, GymMapSamples.json)], section: UUID = GymMapSamples.cave, isArchive: Bool = false
    ) -> SectionMapModel {
        let left = Mutex(answers)
        let (session, base) = StubURLProtocol.session { _ in
            let (status, text) = left.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
            return (status, Data(text.utf8))
        }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        return SectionMapModel(
            gymId: Samples.gym, sectionId: section, isArchive: isArchive, service: service, bare: BareSections())
    }

    private func boulder(
        _ end: String, color: String = "red", isTakenDown: Bool = false, place: GymMapPoint? = nil
    ) -> SectionBoulder {
        SectionBoulder(
            id: Samples.id(end), name: end, grade: "6A", holdColor: color, setOn: nil, rule: nil,
            isTakenDown: isTakenDown, myBest: nil, place: place)
    }

    private func list(
        _ boulders: [SectionBoulder] = [], isClosed: Bool = false, section: UUID = GymMapSamples.cave
    ) -> SectionBoulders {
        SectionBoulders(id: section, name: "Cave", isClosed: isClosed, hasArchive: false, boulders: boulders)
    }

    @Test func itShowsForADrawnOpenSection() async {
        let model = model()
        await model.load(for: list())
        #expect(model.spot(for: list())?.floor.name == "Ground")
    }

    @Test func itDoesNotShowInTheArchiveOrForAClosedSection() async {
        let archive = model(isArchive: true)
        await archive.load(for: list())
        #expect(archive.spot(for: list()) == nil)

        let closed = model()
        await closed.load(for: list(isClosed: true))
        #expect(closed.spot == nil)
        await closed.load(for: list())
        #expect(closed.spot(for: list(isClosed: true)) == nil, "closed after the read")
    }

    @Test func itDoesNotShowWithoutADrawingAMapOrARead() async {
        for section in [Samples.slab, Samples.board] {
            let notDrawn = model(section: section)
            await notDrawn.load(for: list(section: section))
            #expect(notDrawn.spot == nil)
        }
        for answer in [(200, #"{"map":null,"boulders":[]}"#), (404, ""), (500, "")] {
            let none = model([answer])
            await none.load(for: list())
            #expect(none.spot == nil)
        }
    }

    @Test func theRoomIsHeldUntilTheReadIsBack() async {
        let drawn = model()
        #expect(drawn.keepsRoom(for: list()) && drawn.spot == nil)
        #expect(!drawn.keepsRoom(for: list(isClosed: true)))
        #expect(!model(isArchive: true).keepsRoom(for: list()))
        await drawn.load(for: list())
        #expect(!drawn.keepsRoom(for: list()) && drawn.spot != nil)

        for answer in [(200, #"{"map":null,"boulders":[]}"#), (500, "")] {
            let none = model([answer])
            await none.load(for: list())
            #expect(!none.keepsRoom(for: list()), "no gap stays")
        }
    }

    @Test func aSectionFoundBareHoldsNoRoomAgain() async {
        let bare = BareSections()
        let (session, base) = StubURLProtocol.session { _ in (200, Data(#"{"map":null,"boulders":[]}"#.utf8)) }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let first = SectionMapModel(gymId: Samples.gym, sectionId: Samples.cave, service: service, bare: bare)
        await first.load(for: list())
        let again = SectionMapModel(gymId: Samples.gym, sectionId: Samples.cave, service: service, bare: bare)
        #expect(!again.keepsRoom(for: list()))
    }

    @Test func aLaterFailureKeepsThePictureAndAReadWithoutAMapTakesIt() async {
        let model = model([(200, Samples.json), (500, ""), (200, #"{"map":null,"boulders":[]}"#)])
        await model.load(for: list())
        await model.load(for: list())
        #expect(model.spot != nil)
        await model.load(for: list())
        #expect(model.spot == nil)
    }

    @Test func onlyWhatTheFilterLeavesAndWhatLiesInsideHasADot() async {
        let model = model()
        // d001 lies inside the cave, d002 outside, d003 has no place.
        let all = [boulder("d001"), boulder("d002", color: SectionColor.several), boulder("d003", color: "blue")]
        await model.load(for: list(all))
        #expect(model.dots(of: all, reader: GradeReader()).map(\.id) == [Samples.id("d001")])
        #expect(model.dots(of: all, reader: GradeReader(usesFont: false)).first?.grade == GradeScale.label("6A", usesFont: false))
        let filtered = SectionFilter(color: "blue").matches(in: all, usesFont: true)
        #expect(model.dots(of: filtered, reader: GradeReader()).isEmpty)
        let picture = model.picture(of: all, reader: GradeReader())
        #expect(picture?.hasLargeDots == true && picture?.open == Samples.cave)
        #expect(picture?.patches.map(\.name) == ["", "Old"] && picture?.patches.allSatisfy { $0.age == .older } == true)
    }

    @Test func severalColoursMakeAFourPartDot() async {
        let model = model()
        await model.load(for: list())
        let several = boulder("d009", color: SectionColor.several, place: GymMapPoint(x: 5, y: 5))
        #expect(model.dots(of: [several], reader: GradeReader()).first?.colors.count == 4)
    }

    @Test func whatHasNoPlaceIsCounted() async {
        let model = model()
        await model.load(for: list())
        // The map has d003 without a place, d001 with one and d002 outside; it does not know d009.
        let found = list([boulder("d001"), boulder("d002"), boulder("d003"), boulder("d009")])
        #expect(model.unplaced(in: found) == 1)
        #expect(model.unplaced(in: list([boulder("d003", isTakenDown: true)])) == 0)
        #expect(model.unplaced(in: list([boulder("d001")])) == 0)
    }

    @Test func aVisitorsPlacesComeWithTheList() async throws {
        let (api, _) = VisitorGymSamples.api()
        let service = VisitorGymService(api: api)
        let section = try #require(try await service.boulders(of: Samples.cave, in: Samples.gym, archived: false))
        #expect(section.boulders.first?.place == GymMapPoint(x: 2, y: 2))
        let model = SectionMapModel(gymId: Samples.gym, sectionId: Samples.cave, service: service)
        await model.load(for: section)
        #expect(model.dots(of: section.boulders, reader: GradeReader()).map(\.id) == [Samples.id("d001")])
    }

    @Test func itIsFittedAndKnowsWhenItIsAway() async throws {
        let model = model()
        await model.load(for: list())
        let spot = try #require(model.spot)
        #expect(spot.box == CGRect(x: -1.6, y: -1.6, width: 13.2, height: 13.2))
        #expect(spot.height(width: 100, page: 390) == 110 && spot.height(width: 180, page: 390) == 180)
        #expect(spot.height(width: 500, page: 900) == 300 && spot.height(width: 500, page: 390) == 220)
        #expect(SectionSpot.room(page: 390) == 220 && SectionSpot.room(page: 900) == 300)
        model.resize(CGSize(width: 280, height: 280))
        #expect(abs(model.viewport.scale - 20) < 0.001 && !model.isAway)
        model.zoom(by: 1.5, around: CGPoint(x: 140, y: 140))
        #expect(model.isAway)
        let moved = model.viewport
        await model.load(for: list())
        #expect(model.viewport == moved, "the same floor and section keep the zoom")
        model.showWhole()
        #expect(!model.isAway && model.flights == 1)
        model.pan(by: CGSize(width: 40, height: 0))
        #expect(model.isAway)
    }

    @Test func theScaleStopsAtForty() async {
        let model = model()
        await model.load(for: list())
        model.resize(CGSize(width: 2_000, height: 2_000))
        #expect(model.viewport.scale == 40)
    }
}
