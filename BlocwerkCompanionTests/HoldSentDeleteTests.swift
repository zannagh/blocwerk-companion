import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// A new hold that was sent without an answer and is then deleted: the instance is told to delete it by its clientId.
@MainActor
struct HoldSentDeleteTests {
    private nonisolated static let stillSaving = "The add is still being saved."

    /// The first batch gets no answer; the next ones are refused this many times as still being saved, then taken.
    private func model(stillSaving refusals: Int, sent: HoldSentBatches) async -> HoldEditorModel {
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in [] },
            save: { _, batch in
                let count = sent.sent.withLock { $0.append(batch); return $0.count }
                if count == 1 {
                    throw URLError(.networkConnectionLost)
                }
                if count <= 1 + refusals {
                    return .stopped(PanelHoldStopped(message: Self.stillSaving, saved: PanelHoldProgress(savedIds: [:])))
                }
                let ids = Dictionary(uniqueKeysWithValues: batch.added.map { (WallPaths.id($0.clientId), UUID()) })
                return .saved(PanelHoldSaved(savedIds: ids, retired: [], holds: []))
            }))
        await model.load()
        model.add(x: 0.4, y: 0.4)
        return model
    }

    @Test func itIsDeletedByTheIdItWasSentWith() async throws {
        let sent = HoldSentBatches()
        let model = await model(stillSaving: 0, sent: sent)
        let clientId = try #require(model.holds.first?.id)
        await model.save()
        model.delete(clientId)
        #expect(model.deleted == [clientId] && model.hasChanges)
        await model.save()
        let last = try #require(sent.sent.withLock { $0.last })
        #expect(last.added.isEmpty && last.deleted == [clientId])
        #expect(model.holds.isEmpty && !model.hasChanges)
    }

    @Test func aDeleteThatComesWhileTheAddIsStillSavedStays() async throws {
        let sent = HoldSentBatches()
        let model = await model(stillSaving: 1, sent: sent)
        let clientId = try #require(model.holds.first?.id)
        await model.save()
        model.delete(clientId)
        await model.save()
        #expect(model.failure == Self.stillSaving)
        #expect(model.deleted == [clientId] && model.hasChanges)
        await model.save()
        #expect(sent.sent.withLock { $0.map(\.deleted) } == [[], [clientId], [clientId]])
        #expect(!model.hasChanges && model.failure == nil)
    }

    /// An instance from app API 1.22 refuses a batch that adds and deletes one clientId.
    @Test func aBatchSendsTheAddAgainOrTheDeleteNeverBoth() async throws {
        let sent = HoldSentBatches()
        let model = await model(stillSaving: 0, sent: sent)
        let clientId = try #require(model.holds.first?.id)
        await model.save()
        model.delete(clientId)
        model.undo()
        #expect(model.batch.added.map(\.clientId) == [clientId] && model.batch.deleted.isEmpty)
        model.redo()
        #expect(model.batch.added.isEmpty && model.batch.deleted == [clientId])
        model.undo()
        await model.save()
        let batches = sent.sent.withLock { $0 }
        #expect(batches.allSatisfy { Set($0.added.map(\.clientId)).isDisjoint(with: $0.deleted) })
        #expect(batches.last?.added.map(\.clientId) == [clientId] && batches.last?.deleted.isEmpty == true)
    }

    @Test func aHoldThatWasNeverSentIsJustGone() async throws {
        let sent = HoldSentBatches()
        let model = await model(stillSaving: 0, sent: sent)
        model.delete(try #require(model.holds.first?.id))
        #expect(model.deleted.isEmpty && !model.hasChanges)
    }
}
