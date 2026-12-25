import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// Virtual holds are in the editor like any other hold.
@MainActor
struct HoldVirtualTests {
    private let ids = HoldBaseInstance.ids

    private func instance() -> HoldBaseInstance {
        let instance = HoldBaseInstance()
        instance.holds.withLock { holds in
            holds[0] = PanelHold(
                id: ids[0], x: 0.2, y: 0.5, radius: 0.1, shapePoints: nil, color: nil, hasProposedColor: false, category: "Hand",
                material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: true, revision: 0)
        }
        return instance
    }

    @Test func itIsLoadedMovedAndNeverSentAsVirtual() async throws {
        let model = await instance().model()
        #expect(model.holds.map(\.isVirtual) == [true, false, false])
        model.change(ids[0]) { $0.x = 0.3 }
        let body = try JSONEncoder().encode(model.batch.updated)
        #expect(!String(decoding: body, as: UTF8.self).lowercased().contains("virtual"))
        // A size beyond the sliders' stays as long as nobody moves one.
        #expect(model.holds[0].radius == 0.1)
        model.add(x: 0.9, y: 0.9)
        #expect(model.selected?.isVirtual == false)
    }

    @Test func itStaysVirtualThroughASave() async {
        let model = await instance().model()
        model.change(ids[0]) { $0.x = 0.3 }
        model.add(x: 0.9, y: 0.9)
        await model.save()
        #expect(model.holds.first { $0.id == ids[0] }?.isVirtual == true)
    }

    @Test func itIsRemoved() async {
        let instance = instance(), model = await instance.model()
        model.delete(ids[0])
        #expect(model.batch.deleted == [ids[0]])
        await model.save()
        #expect(model.holds.count == 2 && !model.hasChanges)
    }

    @Test func itsOutlineIsDashedAndTheCardSaysSo() async throws {
        let model = await instance().model()
        let hold = try #require(model.holds.first)
        let dash = HoldOutline.dash(hold, in: CGSize(width: 300, height: 500))
        #expect(abs(dash[0] - 2.4) < 0.0001 && abs(dash[1] - 1.6) < 0.0001)
        #expect(HoldOutline.dash(model.holds[1], in: CGSize(width: 300, height: 500)).isEmpty)
        #expect(HoldEditorText.about(hold, uses: 1, isMarked: false) == "Virtual · Used by 1 boulder")
    }
}
