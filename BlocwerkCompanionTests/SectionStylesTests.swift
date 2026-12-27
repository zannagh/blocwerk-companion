import Foundation
import Testing
@testable import Blocwerk

/// The vote on a boulder's page: what the card lists, how a tap counts, and what is sent.
@MainActor
struct SectionStylesTests {
    private typealias Samples = SectionStyleSamples

    private func model(_ service: any GymService = FixtureGymService()) -> SectionStylesModel {
        SectionStylesModel(gymId: Samples.gym, boulderId: Samples.boulder, service: service)
    }

    @Test func anOlderInstancesAnswersDecodeAndShowNothing() throws {
        let detail = try Samples.detail(Samples.detailJSON())
        #expect(detail.tags == nil && detail.maySayStyles == nil && !model().shows(detail))
        let row = #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","name":"Y","grade":null,"holdColor":null,"setOn":null,"rule":null,"isTakenDown":false,"myBest":null}"#
        #expect(try JSONDecoder().decode(SectionBoulder.self, from: Data(row.utf8)).tags == nil)
        let dot = #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000f001","sectionId":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Y","grade":null,"holdColor":null,"setOn":null,"place":null}"#
        #expect(try JSONDecoder().decode(GymMapBoulder.self, from: Data(dot.utf8)).tags == nil)
    }

    @Test func climbersTagsStandStylesFirstTheMostFirstAndTheRestIsOffered() throws {
        let detail = try Samples.detail()
        let card = model()
        #expect(card.listed(detail) == [Samples.dynamic, Samples.power, Samples.crimp] && card.shows(detail))
        let offered = card.offered(detail)
        #expect(!offered.contains(Samples.technical) && !offered.contains(Samples.dynamic) && offered.count == SectionTag.all.count - 4)
        #expect(card.left(detail).isEmpty && !card.logFirst(detail))
    }

    @Test func whatTheGymHasNamedSinceIsNoPartOfTheVoteAndCanBeTakenBack() throws {
        var detail = try Samples.detail()
        detail.myStyles = SectionStyleChoice([Samples.technical, Samples.dynamic])
        let card = model()
        #expect(card.saved(detail) == [Samples.dynamic] && card.left(detail) == [Samples.technical])
        #expect(card.count(of: Samples.dynamic, in: detail) == 2 && card.count(of: Samples.technical, in: detail) == 0)
        detail.maySayStyles = false
        #expect(card.left(detail) == [Samples.dynamic, Samples.technical] && card.logFirst(detail))
        #expect(card.listed(detail) == [Samples.dynamic, Samples.power, Samples.crimp])
    }

    @Test func aNameTheAppDoesNotKnowStandsAfterTheKnownOnes() {
        let tags = SectionTags(styles: ["Slabby", "dynamic"], holdTypes: ["heel-hook"])
        #expect(tags.gym.map(\.name) == ["Dynamic", "Heel hook", "Slabby"])
        #expect(tags.gym.last?.icon == "style-custom" && SectionTag(isStyle: false, name: "Rail").icon == "hold-custom")
    }

    @Test func aTapIsSentAsTheWholeVoteAndCountsUntilTheAnswerHasIt() async throws {
        let answer = #"{"tags":\#(Samples.tags),"mine":{"styles":["Dynamic"],"holdTypes":["Crimp"]}}"#
        let (service, base) = Samples.service { _ in (200, answer) }
        var detail = try Samples.detail()
        detail.myStyles = SectionStyleChoice([Samples.crimp])
        let card = model(service)
        var taken: SectionStyleAnswer?
        let saved = await card.toggle(Samples.dynamic, on: detail) { taken = $0 }
        #expect(saved)
        #expect(taken?.mine == SectionStyleChoice([Samples.dynamic, Samples.crimp]) && card.pending == nil && !card.isBusy)
        let sent = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(sent.httpMethod == "PUT")
        #expect(sent.url?.path() == "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001/boulders/6b1b0c2e-1111-4a6f-9c11-00000000f001/styles")
        let body = try JSONDecoder().decode([String: [String]].self, from: sent.httpBody ?? Data())
        #expect(body == ["styles": ["Dynamic"], "holdTypes": ["Crimp"]])
    }

    @Test func aFourthTagSendsNothing() async throws {
        let (service, base) = Samples.service { _ in (200, "") }
        var detail = try Samples.detail()
        detail.myStyles = SectionStyleChoice([Samples.dynamic, Samples.power, Samples.crimp])
        let card = model(service)
        #expect(card.isFull(detail))
        let saved = await card.toggle(SectionTag(isStyle: true, name: "Funky"), on: detail) { _ in }
        #expect(!saved)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func aVoteThatIsNotSavedGoesBackAndSaysSo() async throws {
        let (service, _) = Samples.service { _ in (400, #"{"message":"Log it first."}"#) }
        let detail = try Samples.detail()
        let card = model(service)
        let saved = await card.toggle(Samples.dynamic, on: detail) { _ in Issue.record("taken") }
        #expect(!saved)
        #expect(card.error == "Log it first." && card.pending == nil && card.count(of: Samples.dynamic, in: detail) == 2)
        for (status, words) in [
            (403, "That was not saved: the instance refused it."),
            (502, "No answer came, so that may not be saved. Please try again."),
        ] {
            let (broken, _) = Samples.service { _ in (status, "") }
            let other = model(broken)
            await other.takeBack(on: detail) { _ in }
            #expect(other.error == words)
        }
    }

    @Test func aReadBegunBeforeTheVoteDoesNotPutTheOldOneBack() async throws {
        let (session, base) = HeldURLProtocol.session(answering: Data(Samples.voted.utf8))
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        let page = SectionBoulderModel(gymId: Samples.gym, boulderId: Samples.boulder, service: service)
        let first = Task { await page.load() }
        let firstAsked = try await waits { HeldURLProtocol.waiting(at: base) == 2 }
        #expect(firstAsked)
        HeldURLProtocol.release(base)
        #expect(await first.value == .boulderOnly)
        let second = Task { await page.load() }
        let secondAsked = try await waits { HeldURLProtocol.waiting(at: base) == 2 }
        #expect(secondAsked)
        page.take(SectionStyleAnswer(tags: nil, mine: SectionStyleChoice([Samples.power])))
        HeldURLProtocol.release(base)
        #expect(await second.value == .nothing)
        let after = try #require(page.detail)
        #expect(after.myStyles == SectionStyleChoice([Samples.power]))
        #expect(after.tags?.gym == [Samples.technical])
    }
}
