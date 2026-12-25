import Foundation
import Testing
@testable import Blocwerk

/// The walk through the suggested colours waits while a finger drags or a save is under way.
@MainActor
struct HoldSuggestedWaitTests {
    @Test func notWhileAFingerDrags() async {
        let session = await HoldSuggestedSupport.walking()
        #expect(session.beginDrag(at: CGPoint(x: 0.1, y: 0.05), onPicked: true))
        session.answerColour(HoldSuggestedSupport.ids[0], "blue", at: 10)
        #expect(!session.goOn(at: 10))
        #expect(session.model.selectedId == HoldSuggestedSupport.ids[0])
        session.endDrag()
        #expect(session.goOn(at: 11))
        #expect(session.model.selectedId == HoldSuggestedSupport.ids[1])
    }

    @Test func notWhileASaveIsUnderWay() async {
        let (release, waiting) = AsyncStream.makeStream(of: Void.self)
        let session = await HoldSuggestedSupport.walking { _, _ in
            for await _ in release {
                break
            }
            return .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: []))
        }
        session.answerColour(HoldSuggestedSupport.ids[0], "blue", at: 10)
        let save = Task { await session.save() }
        while !session.model.isSaving {
            await Task.yield()
        }
        #expect(!session.goOn(at: 10))
        waiting.yield()
        await save.value
        #expect(session.goOn(at: 20))
        #expect(session.model.selectedId == HoldSuggestedSupport.ids[1])
    }
}
