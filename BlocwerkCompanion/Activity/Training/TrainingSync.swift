import Foundation
import Observation

/// Saves a session on the instance after every change. One send at a time, always the newest state; what could not be
/// sent stays in the draft store and goes with the next change, with Finish or when the screen opens again.
@MainActor
@Observable
final class TrainingSync<Draft: SessionDraft> {
    private(set) var isSending = false
    /// What the instance has, by session key: the newest state and the session's id there.
    private var saved: [UUID: (revision: Int, id: UUID)] = [:]
    /// What the instance refused for good, by session key: the state and why.
    private var refused: [UUID: (revision: Int, refusal: TrainingRefusal)] = [:]
    /// An instance without the route.
    private var savesWholeOn: String?

    /// The state that could not be sent last.
    @ObservationIgnored private var failed: TrainingProgress?
    @ObservationIgnored private var sending: Task<TrainingSendOutcome, Never>?
    @ObservationIgnored private let store: TrainingDraftStore

    init(store: TrainingDraftStore) {
        self.store = store
    }

    /// Whether the instance takes a session only as a whole; known after the first try.
    var savesWhole: Bool {
        savesWholeOn != nil
    }

    func isSaved(_ progress: TrainingProgress) -> Bool {
        (saved[progress.key]?.revision ?? 0) >= max(progress.revision, 1)
    }

    /// The session on the instance, once any state of it was saved there.
    func savedId(of progress: TrainingProgress) -> UUID? {
        saved[progress.key]?.id
    }

    /// Why the instance refused exactly this state, or any state of a session that is gone.
    func refusal(of progress: TrainingProgress) -> TrainingRefusal? {
        refused[progress.key].flatMap { $0.refusal.isGone || $0.revision == progress.revision ? $0.refusal : nil }
    }

    /// Goes on with a session the instance refused as it is.
    func goOn(_ progress: TrainingProgress, refused refusal: TrainingRefusal) {
        refused[progress.key] = (progress.revision, refusal)
    }

    /// Goes on with a session the instance has: `progress` is saved there under `id`.
    func goOn(_ progress: TrainingProgress, id: UUID) {
        saved[progress.key] = (progress.revision, id)
    }

    /// Sends what `current` says once it is this send's turn; nil means there is nothing any more. One that waited gives
    /// up when the send before it failed with the same state, unless `insists`: with bad reception each try takes a minute.
    func push(
        using service: any ActivityService, insists: Bool = false, current: @MainActor () -> Draft?
    ) async -> TrainingSendOutcome {
        var outcome = TrainingSendOutcome.saved
        while let sending {
            outcome = await sending.value
        }
        guard let draft = current(), !isSaved(TrainingProgress(draft)) else {
            return .saved
        }
        if !insists, case .failed = outcome, failed == TrainingProgress(draft) {
            return outcome
        }
        if !insists, let refusal = self.refusal(of: TrainingProgress(draft)) {
            return .refused(refusal)
        }
        guard savesWholeOn != service.cacheIdentity else {
            return .noRoute
        }
        savesWholeOn = nil
        isSending = true
        let attempt = Task { await send(draft, using: service) }
        sending = attempt
        return await attempt.value
    }

    /// Sends what is left. The session is complete on the instance when this answers nil.
    func finish(using service: any ActivityService, current: @MainActor () -> Draft?) async -> (any Error)? {
        let key = current()?.clientRequestId
        switch await push(using: service, insists: true, current: current) {
        case .saved:
            if let key {
                store.finish(key, instance: service.cacheIdentity)
            }
            return nil
        case .failed(let error):
            return error
        case .refused(let refusal):
            return refusal
        case .noRoute:
            guard let draft = current() else {
                return nil
            }
            do {
                try await draft.saveWhole(using: service)
                store.clear(draft.clientRequestId, instance: service.cacheIdentity)
                return nil
            } catch {
                return refuse(draft, error, instance: service.cacheIdentity) ?? error
            }
        }
    }

    /// Sends the reader's sessions that are not on the screen, for example yesterday's when today's set began a new one.
    /// One that is refused for good stays behind with its reason; the ones after it still go.
    func sendWaiting(using service: any ActivityService, reader: MarkReader, except key: UUID) async {
        for draft in store.waiting(Draft.self, except: key, instance: service.cacheIdentity, reader: reader) {
            // Still there: it may have been discarded or sent since.
            let isThere = { [store] in store.has(draft.clientRequestId, instance: service.cacheIdentity) }
            if let failure = await finish(using: service, current: { isThere() ? draft : nil }), !(failure is TrainingRefusal) {
                return
            }
        }
    }

    /// Tells the instance about discarded sessions. One it could not be told about stays for the next time.
    func sendThrownAway(using service: any ActivityService, reader: MarkReader) async {
        let instance = service.cacheIdentity
        for key in store.thrownAway(Draft.kind, instance: instance, reader: reader) {
            do {
                try await service.throwAwayTraining(Draft.kind, key: key)
            } catch APIError.status(404), APIError.status(405), APIError.status(410) {
                // Older than the route, so no set of it was saved there; or it is gone already.
            } catch {
                return
            }
            store.clear(key, instance: instance)
        }
    }

    private func send(_ draft: Draft, using service: any ActivityService) async -> TrainingSendOutcome {
        // Here, not after the wait for this task: whoever waits must find it gone.
        defer {
            sending = nil
            isSending = false
        }
        let key = draft.clientRequestId
        let instance = service.cacheIdentity
        do {
            let request = draft.soFar
            let id = try await service.saveTraining(Draft.kind, key: key, soFar: request)
            store.settle(key, revision: request.revision, savedId: id, instance: instance)
            saved[key] = (request.revision, id)
            refused[key] = nil
            return .saved
        } catch APIError.status(404) where !wasSaved(key, instance), APIError.status(405) where !wasSaved(key, instance) {
            savesWholeOn = instance
            return .noRoute
        } catch {
            if let refusal = refuse(draft, error, instance: instance) {
                return .refused(refusal)
            }
            failed = TrainingProgress(draft)
            return .failed(error)
        }
    }

    /// Remembers a refusal for good; nil when `error` is none.
    private func refuse(_ draft: Draft, _ error: any Error, instance: String) -> TrainingRefusal? {
        guard let refusal = TrainingRefusal(error) else {
            return nil
        }
        let progress = TrainingProgress(draft)
        refused[progress.key] = (progress.revision, refusal)
        store.refuse(progress.key, revision: progress.revision, refusal, instance: instance)
        return refusal
    }

    /// A session the instance has in part is never posted whole: it would answer with that part and drop the rest.
    private func wasSaved(_ key: UUID, _ instance: String) -> Bool {
        saved[key] != nil || store.savedId(key, instance: instance) != nil
    }
}
