import CoreGraphics
import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A boulder tapped on the map stands in the panel, and the map stays where it is.
@MainActor
struct GymMapBoulderPanelTests {
    private typealias Samples = GymMapSamples
    private let d001 = Samples.id("d001")

    private func loaded(isVisitor: Bool = false) async -> GymMapModel {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(Samples.json.utf8)) }
        let model = GymMapModel(
            gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)), isVisitor: isVisitor)
        model.sections = Samples.sections
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
        model.open(Samples.cave)
        return model
    }

    private func tapDot(_ model: GymMapModel) -> GymMapDot? {
        model.tap(model.viewport.screen(CGPoint(x: 2, y: 2)), today: Samples.today)
    }

    private func best(_ model: GymMapModel) -> AscentType? {
        model.boulders.first { $0.id == d001 }?.myBest
    }

    @Test func aTapOnADotOpensItInThePanelAndOpensNoPage() async throws {
        let model = await loaded()
        #expect(tapDot(model) == nil)
        let boulder = try #require(model.tapped)
        #expect(boulder.id == d001 && model.level == .half)
        #expect(model.heading.title == model.heading(of: boulder).title)
        #expect(model.heading.detail.hasPrefix("6A"))
    }

    @Test func aBoulderWithoutANameIsNamedByItsColour() async throws {
        let model = await loaded()
        let unnamed = GymMapBoulder(
            id: d001, sectionId: Samples.cave, name: " ", grade: nil, holdColor: "red", setOn: nil, place: nil)
        #expect(model.heading(of: unnamed).title == "A red boulder")
    }

    @Test func theMapIsOnlyPannedNeverZoomedOrFittedAgain() async {
        let model = await loaded()
        let before = model.viewport
        _ = tapDot(model)
        #expect(model.viewport.scale == before.scale)
    }

    @Test func aVisitorsTapStillOpensTheSectionAndAnswersTheDot() async {
        let model = await loaded(isVisitor: true)
        #expect(tapDot(model)?.id == d001)
        #expect(model.tappedId == nil)
    }

    @Test func closingGoesBackToTheSectionAndFilteringLetsItGo() async {
        let model = await loaded()
        _ = tapDot(model)
        model.closeBoulder()
        #expect(model.tapped == nil && model.openId == Samples.cave)
        _ = tapDot(model)
        model.toggleFiltering()
        #expect(model.tapped == nil && model.isFiltering)
    }

    @Test func aFilterThatHidesTheBoulderClosesIt() async {
        let model = await loaded()
        _ = tapDot(model)
        model.narrow(GymMapFilter(colors: ["blue"]))
        #expect(model.tappedId == nil && model.tapped == nil)
        #expect(model.level == .half, "the open section keeps the panel up")
    }

    @Test func aLogShowsOnTheDotAtOnceAndTheBestOneStays() async {
        let model = await loaded()
        model.logged(.send, on: d001)
        #expect(best(model) == .send)
        model.logged(.attempt, on: d001)
        #expect(best(model) == .send, "an attempt does not take a send's place")
        model.logged(.flash, on: d001)
        #expect(best(model) == .flash)
        let dot = model.floor.flatMap { model.dots(of: $0).first { $0.id == d001 } }
        #expect(dot?.checks == 2)
    }

    @Test func closingThePanelDoesNotRefitTheMap() async {
        let model = await loaded()
        model.zoom(by: 2, around: CGPoint(x: 200, y: 250))
        _ = tapDot(model)
        let kept = model.viewport
        model.closeBoulder()
        #expect(model.viewport == kept && model.tapped == nil)
    }

    @Test func closingGoesBackToTheFilterItWasTappedFrom() async {
        let model = await loaded()
        model.toggleFiltering()
        model.zoom(by: 4, around: CGPoint(x: 200, y: 250))
        #expect(model.isFiltering)
        let dot = GymMapDot(id: d001, sectionId: Samples.cave, at: CGPoint(x: 2, y: 2), colors: ["red"], grade: "6A")
        model.openBoulder(dot)
        #expect(!model.isFiltering)
        model.closeBoulder()
        #expect(model.isFiltering)
    }

    /// A model whose map is read with the answers in turn: the status, then the text.
    private func reading(_ first: (Int, String), _ then: (Int, String)? = nil) async -> GymMapModel {
        let answers = Mutex([first] + (then.map { [$0] } ?? []))
        let (session, base) = StubURLProtocol.session { _ in
            let (status, text) = answers.withLock { $0.count > 1 ? $0.removeFirst() : $0[0] }
            return (status, Data(text.utf8))
        }
        let model = GymMapModel(gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        model.sections = Samples.sections
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
        return model
    }

    @Test func aFailedQuietReadSaysNothingAndKeepsTheMap() async {
        let model = await reading((200, Samples.json), (500, ""))
        model.logged(.send, on: d001)
        await model.refresh()
        #expect(!model.failed && model.isShown)
        #expect(best(model) == .send)
    }

    @Test func aQuietReadKeepsALogThatIsNotSentYetAndTakesAnythingBetter() async {
        let model = await reading((200, Samples.json))
        model.logged(.send, on: d001)
        await model.refresh()
        #expect(best(model) == .send, "the instance does not know the send yet")
        model.logged(.flash, on: d001)
        await model.refresh()
        #expect(best(model) == .flash)
        await model.load()
        #expect(best(model) == nil, "a whole read is the instance's word")
    }
}
