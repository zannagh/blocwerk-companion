import Foundation

extension DebugLaunch {
    /// Writes from an earlier sign-in, which the wall list asks about (`-bwUnclearWrites YES`).
    static var unclearSample: [QueuedMark] {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwUnclearWrites") else {
            return []
        }
        let actions: [MarkAction] = [
            .logAttempt(type: .send, requestId: UUID(), at: .now), .logAttempt(type: .attempt, requestId: UUID(), at: .now),
            .addComment(text: "The heel makes it.", requestId: UUID()),
        ]
        return actions.enumerated().map { index, action in
            QueuedMark(
                wallId: UUID(), boulderId: UUID(), action: action,
                createdAt: .now.addingTimeInterval(TimeInterval(index - 3) * 86_400), ownerTag: "earlier")
        }
        #else
        []
        #endif
    }

    /// The same with only a training session (`-bwUnclearTraining YES`).
    @MainActor
    static func keepUnclearTraining(instance: String) {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "bwUnclearTraining") else {
            return
        }
        let last = Date.now.addingTimeInterval(-3 * 86_400)
        let draft = HangboardDraft(
            edgeSize: 20, weight: 5, sets: [12, 10, 9], clientRequestId: UUID(), revision: 3,
            firstSetAt: last.addingTimeInterval(-600), lastSetAt: last)
        let store = TrainingDraftStore()
        store.remove(instance: instance) { _ in true }
        store.save(draft, instance: instance, reader: MarkReader(keyTag: "earlier"))
        #endif
    }
}
