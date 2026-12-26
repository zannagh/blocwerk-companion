import Foundation
import Testing
@testable import Blocwerk

/// What the hold editor offers for a training photo's labels, and still offers for a wall's holds.
@MainActor
struct TrainingLabelOffersTests {
    private func session(_ offers: HoldEditorOffers, labels: FakeLabels = TrainingLabelSourceTests.labels) async -> HoldEditorSession {
        let holds = labels.holds.map { $0.panelHold(control: nil) }
        let source = PanelHoldSource(load: { _ in holds }, save: { _, _ in throw CancellationError() })
        let model = HoldEditorModel(panelId: UUID(), source: source, offers: offers)
        await model.load()
        return HoldEditorSession(model: model, tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
    }

    @Test func labelsOfferNothingOfWhatALabelDoesNotHave() async {
        let session = await session(.labels)
        session.layers.heat = true
        let offers = session.model.offers
        #expect(!offers.marks && !offers.stacking && !offers.boulders && !offers.joins && !offers.directions)
        #expect(!session.barTools.contains(.mark) && !session.hasRelatives(.shape) && session.hasRelatives(.select))
        #expect(!session.showsHeat && !session.model.takesDirections)
        #expect(!session.highlights.map(\.key).contains(.usage) && !session.highlights.map(\.key).contains(.changes))
        #expect(offers.photoName == "Training photo")
    }

    @Test func theWallStillOffersAllOfIt() async {
        let session = await session(.wall)
        session.layers.heat = true
        let offers = session.model.offers
        #expect(offers.marks && offers.stacking && offers.boulders && offers.joins && offers.directions)
        #expect(session.barTools == [.select, .add, .shape, .colour, .mark] && session.hasRelatives(.shape))
        #expect(session.showsHeat && session.model.takesDirections && offers.photoName == "Panel photo")
        #expect(session.highlights.map(\.key) == [.changes, .usage, .missing, .suggested])
    }

    @Test func theQuestionBeforeRemovingALabelSaysNothingOfBoulders() async {
        let session = await session(.labels)
        let hold = session.model.holds[0]
        session.askToRemove(hold.id)
        #expect(session.removal?.id == hold.id && HoldEditorText.removalTitle(hold) == "Remove “Jug”?")
        #expect(HoldEditorText.removalMessage(hold, in: session.model) == "Undo or Discard takes it back until you save.")
    }

    @Test func theUncheckedHoldsAreHighlightedBeforeAndAfterASave() async throws {
        let service = FakeWallTrainingService()
        let id = UUID()
        service.state.withLock { $0.labels[id] = TrainingLabelSourceTests.labels }
        let editing = TrainingHoldEditing(projectId: id, service: service, store: UserDefaults(suiteName: UUID().uuidString)!)
        await editing.open()
        let session = try #require(editing.session)
        let ids = session.model.holds.map(\.id)
        session.show(.unchecked)
        #expect(session.highlighted?.count == 3 && session.highlights.map(\.key) == [.unchecked, .missing])
        #expect(editing.holder?.detection(of: ids[0]) == "Detected as a volume" && editing.holder?.detection(of: ids[1]) == "Detected")

        // The instance counts a changed hold as checked; the fake lists the detected ones.
        session.model.delete(ids[2])
        await session.save()
        #expect(session.highlighted?.count == 2 && Set(session.walkHolds.map(\.id)) == [ids[0], ids[1]])
    }
}
