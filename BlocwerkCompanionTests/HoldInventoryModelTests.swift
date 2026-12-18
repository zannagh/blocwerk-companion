import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct HoldInventoryModelTests {
    private typealias Support = HoldInventorySupport

    private func data(_ holds: [(HoldsDocumentProduct?, WallDocumentPanel?)]) -> WallData {
        WallData(
            wall: Support.wall([Support.centre, Support.right]), holds: Support.document(holds), boulders: nil,
            comments: nil, mine: .none)
    }

    @Test func itGroupsTheWallsDocumentsAndNamesTheWall() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(Support.jug, Support.centre), (Support.jug, Support.right), (Support.pinch, Support.centre)]))

        #expect(model.wallName == "Attic")
        #expect(model.shown.map(\.product) == [Support.jug, Support.pinch])
        #expect(model.shown.first?.panels.map(\.panel) == ["Centre panel", "Right panel"])
    }

    @Test func theSortAndTheFilterChooseWhatIsShown() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(Support.jug, Support.centre), (Support.jug, Support.right), (Support.pinch, Support.centre)]))

        model.sort = .fewestFirst
        #expect(model.shown.map(\.product) == [Support.pinch, Support.jug])
        model.manufacturer = "Kilter"
        #expect(model.shown.map(\.product) == [Support.pinch])
    }

    @Test func aManufacturerTheNextReadNoLongerListsIsNotKept() {
        let model = HoldInventoryModel(wallId: UUID())
        model.show(data([(Support.jug, Support.centre), (Support.pinch, Support.centre)]))
        model.manufacturer = "Kilter"

        model.show(data([(Support.jug, Support.centre)]))

        #expect(model.manufacturer.isEmpty)
        #expect(model.shown.map(\.product) == [Support.jug])
    }

    @Test func withoutASourceItAsksToSignIn() async {
        let model = HoldInventoryModel(wallId: UUID())
        await model.load(from: nil)

        guard case .failed(let message) = model.state else {
            Issue.record("expected a failure")
            return
        }
        #expect(message == "Sign in to see this wall's holds.")
        #expect(model.shown.isEmpty)
    }
}
