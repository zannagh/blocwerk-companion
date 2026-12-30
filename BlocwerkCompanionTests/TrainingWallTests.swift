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
