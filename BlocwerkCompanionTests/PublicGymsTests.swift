import Foundation
import Testing
@testable import Blocwerk

/// The list of gyms for somebody signed out, and the ways into one.
@MainActor
struct PublicGymsTests {
    private typealias Samples = VisitorGymSamples

    private func page(_ name: String, next: Int?) -> (Int, String) {
        let gym = #"{"id":"\#(UUID())","name":"\#(name)","address":"a"}"#
        return (200, #"{"gyms":[\#(gym)],"nextPage":\#(next.map(String.init) ?? "null")}"#)
    }

    @Test func thePagesAreAddedAndAFailedOneCanBeAskedAgain() async {
        let (api, base) = Samples.turns([page("A", next: 1), (500, ""), page("B", next: nil)])
        let model = PublicGymsModel(api: api)
        await model.load()
        await model.more()
        #expect(model.gyms.map(\.name) == ["A"] && model.failed && model.nextPage == 1)
        await model.more()
        #expect(model.gyms.map(\.name) == ["A", "B"] && !model.failed && model.nextPage == nil)
        #expect(StubURLProtocol.recorded(for: base).last?.url?.query() == "page=1")
    }

    @Test func itStopsAtTheLastPageRead() async {
        let (api, _) = Samples.turns([page("A", next: PublicGymsModel.maxPages)])
        let model = PublicGymsModel(api: api)
        await model.load()
        #expect(model.nextPage == nil)
    }

    @Test func noRouteAndNoGymShowNothingAndAFailureSaysSo() async {
        for answer in [(404, ""), (200, #"{"gyms":[],"nextPage":null}"#)] {
            let (api, _) = Samples.turns([answer])
            let model = PublicGymsModel(api: api)
            await model.load()
            #expect(model.gyms.isEmpty && !model.failed)
        }
        let (api, _) = Samples.turns([(500, "")])
        let model = PublicGymsModel(api: api)
        await model.load()
        #expect(model.gyms.isEmpty && model.failed)
    }

    @Test func aVisitorSeesThisGymsSectionsAndBoulders() {
        let (gym, other, id) = (Samples.gym, UUID(), UUID())
        #expect(PublicGymBrowser.allows(.gymSection(gymId: gym, sectionId: id), in: gym))
        #expect(PublicGymBrowser.allows(.sectionBoulder(gymId: gym, sectionId: nil, boulderId: id), in: gym))
        let refused: [WallRoute] = [
            .gymSection(gymId: gym, sectionId: id, isArchive: true), .gymSection(gymId: other, sectionId: id),
            .sectionBoulder(gymId: other, sectionId: id, boulderId: id), .gym(gym), .wall(id), .member(id),
            .addSectionBoulders(gymId: gym, sectionId: id),
            .editSectionBoulder(gymId: gym, sectionId: id, boulderId: id),
        ]
        for route in refused {
            #expect(!PublicGymBrowser.allows(route, in: gym), "\(route)")
        }
    }

    private let origin = URL(string: "https://blocwerk.app")!

    private func received(_ path: String, signedIn: Bool = false, active: String = "https://blocwerk.app") -> AppLinkModel {
        let model = AppLinkModel()
        model.receive(
            URL(string: "https://blocwerk.app/\(path)")!, active: URL(string: active)!, known: [origin],
            signedIn: signedIn)
        return model
    }

    @Test func aLinkOpensTheGymForSomebodySignedOut() {
        let (gym, id) = (Samples.gym, Samples.cave)
        #expect(received("gyms/\(gym)").gymVisit?.pages == [])
        let section = received("gyms/\(gym)/sections/\(id)")
        #expect(section.gymVisit?.gymId == gym && section.webPage == nil && section.pages == nil)
        #expect(section.gymVisit?.pages == [.gymSection(gymId: gym, sectionId: id)])
        #expect(received("gyms/\(gym)/boulders/\(id)").gymVisit?.pages
            == [.sectionBoulder(gymId: gym, sectionId: nil, boulderId: id)])
    }

    @Test func otherLinksStayAsTheyWere() {
        let (gym, id) = (Samples.gym, Samples.cave)
        for model in [
            received("gyms/\(gym)/sections/\(id)?archive=true"), received("walls/\(id)/reports"),
            received("gyms/\(gym)", active: "https://self.example"),
        ] {
            #expect(model.gymVisit == nil && model.webPage != nil)
        }
        let signedIn = received("gyms/\(gym)", signedIn: true)
        #expect(signedIn.gymVisit == nil && signedIn.pages == [.gym(gym)])
    }
}
