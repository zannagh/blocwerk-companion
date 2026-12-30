import Foundation
import Testing
@testable import Blocwerk

/// Pull directions on a training photo's labels.
@MainActor
struct TrainingArrowTests {
    private let setup = TrainingHoldSession()

    private func open(takesArrows: Bool) async throws -> HoldEditorSession {
        setup.service.state.withLock { $0.takesArrows = takesArrows }
        return try #require(await setup.open(nil).session)
    }

    @Test func thePullToolIsThereOnlyWhereTheInstanceTakesArrows() async throws {
        let without = try await open(takesArrows: false)
        #expect(!without.barTools.contains(.pull) && !without.barTools.contains(.mark))

        let with = try await open(takesArrows: true)
        #expect(with.model.takesDirections && with.barTools.contains(.pull) && !with.barTools.contains(.mark))
        #expect(!with.hasRelatives(.pull))
    }

    @Test func aSaveNamesBothArrowsAlsoAsNull() throws {
        var hold = TrainingLabelHold.added(x: 0.5, y: 0.5)
        hold.pull = DocumentPoint(dx: 0, dy: 0.05)
        let sent = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(hold)) as? [String: Any])
        #expect(sent["pull"] is [String: Any])
        #expect(sent.keys.contains("squeeze") && sent["squeeze"] is NSNull)
    }

    @Test func anUpdateSetsAndClearsAnArrow() {
        var hold = TrainingLabelHold.added(x: 0.5, y: 0.5)
        var update = PanelHoldUpdate(id: hold.id)
        update.pull = .some(DocumentPoint(dx: 0, dy: 0.05))
        hold = hold.updated(by: update)
        #expect(hold.pull == DocumentPoint(dx: 0, dy: 0.05))
        update.pull = .some(nil)
        #expect(hold.updated(by: update).pull == nil)
        #expect(hold.updated(by: PanelHoldUpdate(id: hold.id)).pull == hold.pull)
    }
}
