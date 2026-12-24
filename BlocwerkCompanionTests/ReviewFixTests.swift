import Foundation
import Testing
@testable import Blocwerk

/// The setter's kept grade, the instance's sentences in the pill, and the first grade of a new circuit.
@MainActor
struct ReviewFixTests {
    @Test func theGradeAPickerOpenedWithStaysOffered() {
        var choice = SetterGradeChoice(opened: "6B+/6C")
        choice.label = "6C"
        #expect(choice.offered(inBetween: false, kept: nil, current: choice.grade).contains("6B+/6C"))
        #expect(choice.offered(inBetween: false, kept: "6A/6A+", current: choice.grade).contains("6A/6A+"))
    }

    @Test func theSentencesAreShownOneAfterTheOtherAndNotCovered() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([.noted("One."), .noted("Two.")]), file: nil)
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(true)))
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(false)))
        await queue.settle()
        let model = SyncStatusModel()
        model.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        model.update(SyncSnapshot(pending: 2))
        #expect(model.showNotice(from: queue.takeNotice) == "One.")
        model.update(SyncSnapshot())
        model.flash("TopLogger synced")
        #expect(model.pill?.label == "One.")
        #expect(model.showNotice(from: queue.takeNotice) == nil && queue.notices == ["Two."])
        model.update(SyncSnapshot(isOnline: false))
        #expect(model.bubble?.kind == .offline)
        #expect(model.showNotice(from: queue.takeNotice) == "Two.")
    }

    @Test func aNewCircuitStartsWithAGradeOfTheScale() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: wall)
        for (grade, expected) in [("6a", "6A"), ("v4+", "V4+"), ("Easy", "3")] {
            model.grade = grade
            model.setCircuit(true)
            #expect(model.lapGrades == [expected])
        }
    }
}
