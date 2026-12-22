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
}
