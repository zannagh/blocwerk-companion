import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A wall's switch for training photos.
@MainActor
struct TrainingWallTests {
    private let wallId = UUID()

    private func client(_ status: Int, _ body: String) -> (HTTPWallTrainingService, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, Data(body.utf8)) }
        return (HTTPWallTrainingService(client: APIClient(baseURL: base, session: session)), base)
    }

    private final class Count: Sendable {
        let value = Mutex(0)
    }

    private static let off = #"""
        {"on":false,"since":null,"textChanged":false,"canSwitchOn":true,"photos":0,
        "text":{"version":2,"paragraphs":["One.","Two."]},"notice":null}
        """#

    @Test func theSwitchIsReadAndAgreedToWithTheShownVersion() async throws {
        let (service, base) = client(200, Self.off)
        let model = TrainingWallModel(wallId: wallId)
        await model.load(service)
        #expect(model.state?.on == false && model.state?.text.paragraphs == ["One.", "Two."])
        #expect(await model.switchOn(service, textVersion: 2))
        let put = try #require(StubURLProtocol.recorded(for: base).first { $0.httpMethod == "PUT" })
        #expect(put.url?.path() == "/api/v1/walls/\(WallPaths.id(wallId))/training")
        let body = try JSONSerialization.jsonObject(with: try #require(put.httpBody)) as? [String: Int]
        #expect(body == ["textVersion": 2])
    }

    @Test func whoIsNotTheOwnerHasNoCard() async {
        let (service, _) = client(404, "")
        let model = TrainingWallModel(wallId: wallId)
        await model.load(service)
        #expect(model.state == nil && model.failure == nil)
    }

    @Test func aChangedTextIsRefusedWithTheInstancesSentence() async {
        let (service, _) = client(409, #"{"message":"The text has changed. Read it again."}"#)
        let model = TrainingWallModel(wallId: wallId)
        #expect(await !model.switchOn(service, textVersion: 1))
        #expect(model.failure == "The text has changed. Read it again." && !model.isBusy)
    }

    @Test func afterAnUpdateOnlyASwitchThatIsOnIsOffered() async throws {
        let (service, base) = client(200, Self.off)
        let model = TrainingWallModel(wallId: wallId)
        await model.offerAfterUpdate(service)
        #expect(!model.hasOffer)
        #expect(StubURLProtocol.recorded(for: base).allSatisfy { $0.url?.lastPathComponent != "offer" })
    }

    /// A wall with the switch on, one panel to make, and every "Make" refused; each read of the offer is a new generation.
    private func offering() -> (HTTPWallTrainingService, URL) {
        let reads = Count()
        let on = Self.off.replacingOccurrences(of: #""on":false"#, with: #""on":true"#)
        let panel = WallPaths.id(UUID())
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "POST" {
                return (409, Data(#"{"message":"The wall has changed."}"#.utf8))
            }
            guard request.url?.lastPathComponent == "offer" else {
                return (200, Data(on.utf8))
            }
            let generation = reads.value.withLock { count in
                count += 1
                return count
            }
            let body = #"{"generation":\#(generation),"panels":[{"panelId":"\#(panel)","col":0,"row":0,"holds":4,"toCheck":0}]}"#
            return (200, Data(body.utf8))
        }
        return (HTTPWallTrainingService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func notThisTimeStaysWhenThePageComesBack() async {
        let (service, _) = offering()
        let model = TrainingWallModel(wallId: wallId)
        await model.offerAfterUpdate(service)
        #expect(model.hasOffer)
        model.dismissOffer()
        await model.offerAfterUpdate(service)
        #expect(!model.hasOffer)
    }

    @Test func aRefusedOfferIsReadAgain() async {
        let (service, _) = offering()
        let model = TrainingWallModel(wallId: wallId)
        await model.offerAfterUpdate(service)
        await model.makePhotos(service)
        #expect(model.offer?.generation == 2 && model.failure == "The wall has changed." && model.hasOffer)
    }

    /// A wall with the switch on and as many photos as `photos` says at the moment.
    private func switchedOn(_ photos: Count) -> (HTTPWallTrainingService, URL) {
        let on = Self.off.replacingOccurrences(of: #""on":false"#, with: #""on":true"#)
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "DELETE" {
                return (200, Data(#"{"photosTakenBack":2}"#.utf8))
            }
            let count = photos.value.withLock { $0 }
            return (200, Data(on.replacingOccurrences(of: #""photos":0"#, with: #""photos":\#(count)"#).utf8))
        }
        return (HTTPWallTrainingService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func switchingOffAsksWithThePhotosThereAreNow() async {
        let photos = Count()
        let (service, _) = switchedOn(photos)
        let model = TrainingWallModel(wallId: wallId)
        await model.load(service)
        photos.value.withLock { $0 = 3 }
        await model.askToSwitchOff(service)
        #expect(model.switchOffQuestion?.photos == 3 && !model.hasCountChanged)
    }

    @Test func photosMadeWhileAskedAreAskedAboutAgain() async throws {
        let photos = Count()
        let (service, base) = switchedOn(photos)
        let model = TrainingWallModel(wallId: wallId)
        await model.askToSwitchOff(service)
        let asked = try #require(model.switchOffQuestion)
        model.dropSwitchOffQuestion()
        photos.value.withLock { $0 = 2 }
        await model.switchOff(service, asked: asked)
        let deletes = { StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "DELETE" }.count }
        #expect(deletes() == 0 && model.hasCountChanged && model.switchOffQuestion?.photos == 2)

        await model.switchOff(service, asked: try #require(model.switchOffQuestion))
        #expect(deletes() == 1)
    }

    @Test func whatIsSaidAboutTrainedModelsIsTheTextsOwnWord() async throws {
        let (service, _) = client(200, Self.off)
        let wall = try await service.wall(wallId)
        #expect(wall.takenBackText.hasSuffix("A model that was already trained keeps what it learned."))
    }

    @Test func agreeingHereTakesTheInstancesWordsAboutWhatIsUsed() async throws {
        let (older, _) = client(200, Self.off)
        #expect(try await older.wall(wallId).canAgreeHere == false)

        let facts = #"""
            "facts":{"used":{"heading":"What is used","items":["The photos"]},
            "notUsed":{"heading":"What is not","items":["The wall's name"]},"note":"Only you can change this."},
            """#
        let (service, _) = client(200, Self.off.replacingOccurrences(of: #""on":false,"#, with: #""on":false,"# + facts))
        let wall = try await service.wall(wallId)
        #expect(wall.canAgreeHere && wall.facts?.used.items == ["The photos"])
        #expect(wall.facts?.notUsed.heading == "What is not" && wall.facts?.note == "Only you can change this.")
    }

    @Test func theCropStateSaysWhetherATrainingPhotoGoes() throws {
        let read = { (extra: String) in
            try DocumentDecoder.decode(PanelCropState.self, from: Data("""
                {"isCropped":false,"crop":null,"photoRevision":1,"removedHoldCount":0\(extra)}
                """.utf8))
        }
        #expect(try read("").takesTrainingPhotoBack == nil)
        #expect(try read(#","takesTrainingPhotoBack":true"#).takesTrainingPhotoBack == true)
    }

    @Test func theOfferNamesItsPanelsAndWhatIsLeft() throws {
        let made = UUID(), open = UUID()
        let offer = TrainingWallOffer(generation: 3, panels: [
            TrainingWallPanel(panelId: made, col: 0, row: 0, holds: 4, toCheck: 0, projectId: UUID()),
            TrainingWallPanel(panelId: open, col: 1, row: 0, holds: 40, toCheck: 3),
        ])
        #expect(offer.open.map(\.panelId) == [open] && offer.name(of: open) == "Panel 2")
        #expect(offer.open[0].holdsText == "3 of 40 holds to check")
        #expect(TrainingWallMade(made: [], alreadyThere: [made], refused: []).summary == "These photos are there already")
        #expect(TrainingWallMade(made: [open], alreadyThere: [], refused: []).summary == "1 training photo made")
    }
}
