import Foundation

/// What the reader can do about a session the instance refused.
@MainActor
struct RefusedTraining {
    let draft: StoredTrainingDraft
    var store = TrainingDraftStore()

    /// For example "Your pull-up session of 23 Dec 2026 at 18:02 (3 sets) was not accepted. …".
    var sentence: String {
        let session = draft.session
        let kind = draft.kind == .hangboard ? "hangboard" : "pull-up"
        let day = (session?.firstSetAt ?? draft.savedAt).map { " of \($0.formatted(date: .abbreviated, time: .shortened))" } ?? ""
        let sets = session.map { " (\($0.soFar.sets) set\($0.soFar.sets == 1 ? "" : "s"))" } ?? ""
        return "Your \(kind) session\(day)\(sets) was not accepted. \(draft.refused ?? "") It is kept on this iPhone."
    }

    /// Sends it once more, as it is. Nil when the instance has it now.
    func sendAgain(using service: any ActivityService) async -> (any Error)? {
        switch draft.kind {
        case .hangboard: await send(HangboardDraft.self, using: service)
        case .pullups: await send(PullupDraft.self, using: service)
        }
    }

    /// The sets go, and the instance is told, now or later.
    func discard(using service: any ActivityService, reader: MarkReader) async {
        store.throwAway(draft.id, kind: draft.kind, instance: service.cacheIdentity, reader: reader)
        await Self.sendThrownAway(using: service, reader: reader, store: store)
    }

    /// Tells the instance about everything the reader discarded while it could not be reached.
    static func sendThrownAway(
        using service: any ActivityService, reader: MarkReader, store: TrainingDraftStore = TrainingDraftStore()
    ) async {
        await TrainingSync<HangboardDraft>(store: store).sendThrownAway(using: service, reader: reader)
        await TrainingSync<PullupDraft>(store: store).sendThrownAway(using: service, reader: reader)
    }

    private func send<Draft: SessionDraft>(_ type: Draft.Type, using service: any ActivityService) async -> (any Error)? {
        guard let session = draft.session as? Draft else {
            return TrainingRefusal(reason: "Its sets cannot be read any more.")
        }
        return await TrainingSync<Draft>(store: store).finish(using: service) {
            store.has(draft.id, instance: service.cacheIdentity) ? session : nil
        }
    }
}
