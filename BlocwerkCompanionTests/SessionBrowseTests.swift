import Foundation
import Testing
@testable import Blocwerk

/// Where Browse leads during a session: the last boulder looked at there, tapped again the place's browser.
@MainActor
struct SessionBrowseTests {
    private let wall = UUID()
    private let gym = UUID()
    private let section = UUID()

    private var onWall: SessionPlace { .wall(wall) }
    private var browser: WallRoute { .wallPage(wallId: wall, page: .boulders) }
    private var climbed: WallRoute { .boulder(wallId: wall, boulderId: WallFixtureIDs.pinky) }

    private func session(wall: UUID? = nil, gym: UUID? = nil) -> ClimbingSession {
        ClimbingSession(id: UUID(), wallId: wall, startedAt: .now, endedAt: nil, gymId: gym)
    }

    private func step(shown: Bool = false, pages: [WallRoute] = [], last: WallRoute?) -> SessionBrowse {
        SessionBrowse.step(in: onWall, isShown: shown, pages: pages, last: last)
    }

    @Test func aSessionIsInOnePlaceOrNone() {
        #expect(SessionPlace(nil) == nil)
        #expect(SessionPlace(session()) == nil)
        #expect(SessionPlace(session(wall: wall)) == .wall(wall))
        #expect(SessionPlace(session(gym: gym)) == .gym(gym))
        #expect(SessionPlace.gym(gym).browser == .gym(gym))
    }

    @Test func fromAnotherTabTheLastBoulderShows() {
        #expect(step(last: climbed) == .open([browser, climbed]))
        // Whatever was looked at elsewhere since.
        let elsewhere = WallRoute.boulder(wallId: UUID(), boulderId: UUID())
        #expect(step(pages: [.wall(UUID()), elsewhere], last: climbed) == .open([browser, climbed]))
        #expect(step(pages: [.wall(wall)], last: climbed) == .open([browser, climbed]))
    }

    @Test func withoutALastBoulderTheBrowserShows() {
        #expect(step(last: nil) == .open([browser]))
        #expect(step(pages: [.gym(gym)], last: nil) == .open([browser]))
    }

    @Test func aBoulderStillOpenStaysAsItWasLeft() {
        #expect(step(pages: [.wall(wall), climbed], last: climbed) == .stay)
        #expect(step(pages: [climbed, .view3D(wallId: wall, boulderId: nil)], last: climbed) == .stay)
    }

    @Test func tappedAgainTheBrowserShowsFromEverywhere() {
        for pages in [[], [browser], [browser, climbed], [.wall(UUID())], [.holdEditor(wall)]] as [[WallRoute]] {
            #expect(step(shown: true, pages: pages, last: climbed) == .open([browser]))
        }
    }

    /// A look at another tab must not cost what is being made.
    @Test func aFormLeftForAnotherTabStays() {
        for form in [.newBoulder(wallId: wall, variantOf: nil), .holdEditor(UUID()), .wallBorder(wall), .createWall] as [WallRoute] {
            #expect(step(pages: [browser, form], last: climbed) == .stay)
            #expect(step(pages: [form], last: nil) == .stay)
        }
    }

    @Test func aGymsBoulderIsUnderItsSection() {
        let last = WallRoute.sectionBoulder(gymId: gym, sectionId: section, boulderId: UUID())
        let step = SessionBrowse.step(in: .gym(gym), isShown: false, pages: [], last: last)
        #expect(step == .open([.gym(gym), .gymSection(gymId: gym, sectionId: section), last]))
        // Opened by a link, which does not name the section.
        let linked = WallRoute.sectionBoulder(gymId: gym, sectionId: nil, boulderId: last.boulderId!)
        #expect(SessionBrowse.step(in: .gym(gym), isShown: false, pages: [linked], last: last) == .stay)
    }

    @Test func eachPlaceKeepsItsOwnLastBoulder() {
        let memory = LastBoulders()
        let other = WallRoute.boulder(wallId: UUID(), boulderId: UUID())
        let inGym = WallRoute.sectionBoulder(gymId: gym, sectionId: section, boulderId: UUID())
        for route in [climbed, other, inGym] {
            memory.looked(at: route, isThere: true)
        }
        #expect(memory.route(in: onWall) == climbed)
        #expect(memory.route(in: .gym(gym)) == inGym)
        let next = WallRoute.boulder(wallId: wall, boulderId: UUID())
        memory.looked(at: next, isThere: true)
        #expect(memory.route(in: onWall) == next)
    }

    @Test func aBoulderThatIsGoneIsForgotten() {
        let memory = LastBoulders()
        memory.looked(at: climbed, isThere: true)
        // An archived one looked at does not take its place.
        memory.looked(at: .boulder(wallId: wall, boulderId: UUID()), isThere: false)
        #expect(memory.route(in: onWall) == climbed)
        memory.looked(at: climbed, isThere: false)
        #expect(memory.route(in: onWall) == nil)
        #expect(memory.missed == nil, "the reader opened it, so its page stays")
    }

    @Test func onlyOneThatBrowseOpenedGoesBackToTheBrowser() {
        let memory = LastBoulders()
        memory.looked(at: climbed, isThere: true)
        memory.opens(climbed)
        memory.looked(at: climbed, isThere: false)
        #expect(memory.missed == climbed)
        memory.leftMissed()
        #expect(memory.missed == nil)
        // Seen to be there: archived later, while it is on screen, it stays on screen.
        memory.opens(climbed)
        memory.looked(at: climbed, isThere: true)
        memory.looked(at: climbed, isThere: false)
        #expect(memory.missed == nil)
    }

    @Test func anotherAccountOrInstanceStartsWithNone() {
        let bar = TabBarState()
        bar.lastBoulders.looked(at: climbed, isThere: true)
        bar.reset()
        #expect(bar.lastBoulders.route(in: onWall) == nil)
    }

    @Test func aBouldersPageKnowsWhetherItIsThere() async throws {
        let source = FixtureWallDataSource()
        let model = BoulderViewModel(wallId: WallFixtureIDs.wide, boulderId: WallFixtureIDs.pinky)
        #expect(model.isThere == nil)
        await model.load(from: nil)
        #expect(model.isThere == nil, "not read is not gone")
        await model.load(from: source)
        #expect(model.isThere == true)
        let gone = BoulderViewModel(wallId: WallFixtureIDs.wide, boulderId: UUID())
        await gone.load(from: source)
        #expect(gone.isThere == false)
    }

    @Test func aGymsBoulderKnowsItToo() async throws {
        for (name, isThere) in [("Yellow", true), ("Project", false), ("Red", false)] {
            let boulder = try #require(FixtureGymService.now.first { $0.name == name })
            let model = SectionBoulderModel(gymId: FixtureGymService.gymId, boulderId: boulder.id, service: FixtureGymService())
            #expect(model.isThere == nil)
            await model.load()
            #expect(model.isThere == isThere, "\(name)")
        }
    }
}
