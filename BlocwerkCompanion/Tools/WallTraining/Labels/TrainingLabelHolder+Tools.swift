import Foundation

/// The hold editor's merge and split on the labels held: each is saved at once, so the labels are read again after it.
extension TrainingLabelHolder {
    func toolSource(_ routes: TrainingHoldRoutes) -> HoldToolSource {
        HoldToolSource(
            previewMerge: { first, second in
                try await self.asking { try await routes.previewMerge(first, second) }
            },
            merge: { kept, removed in
                try await self.changing { stamp in try await routes.merge(kept, removed, stamp) }
            },
            previewSplit: { holdId, stroke in
                try await self.asking { try await routes.previewSplit(holdId, stroke) }
            },
            split: { holdId, request in
                try await self.changing { stamp in try await routes.split(holdId, request.stroke, stamp) }
            },
            undo: { batchId in
                let undo = try await self.asking(mayChange: true) { try await routes.undo(batchId) }
                if let stamp = undo.stamp {
                    await self.readChanged(to: stamp)
                } else if !undo.reverted {
                    await self.checkStillCurrent()
                }
                return HoldToolUndo(reverted: undo.reverted, error: undo.error)
            },
            hasBoulders: false,
            unknownFailure: "Something went wrong and the change may not have been made. Load the newest labels to see them as they are.")
    }

    private func changing(_ call: (Int) async throws -> TrainingToolResult) async throws -> HoldToolResult {
        guard !isStale else {
            throw APIError.rejected(message: TrainingText.savedMeanwhile)
        }
        let at = stamp
        let done = try await asking(mayChange: true) { try await call(at) }
        await readChanged(to: done.stamp)
        return done.result
    }

    /// A refusal is worded for labels. A change with no word from the instance may have been made: the labels held
    /// count as old.
    private func asking<T>(mayChange: Bool = false, _ call: () async throws -> T) async throws -> T {
        do {
            return try await call()
        } catch APIError.rejected(let message) where TrainingText.isSavedMeanwhile(message) || TrainingText.isHoldGone(message) {
            markStale()
            throw APIError.rejected(message: TrainingText.savedMeanwhile)
        } catch let error as APIError where APIError.isRefusal(error) {
            throw APIError.rejected(message: TrainingText.message(for: error))
        } catch {
            guard mayChange else {
                // A preview changes nothing: it is asked again.
                throw APIError.rejected(message: TrainingText.previewLost)
            }
            markStale()
            throw error
        }
    }
}
