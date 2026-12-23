import Foundation
import Observation

/// Saves a session on the instance after every change. One send at a time, always the newest state; what could not be
/// sent stays in the draft store and goes with the next change, with Finish or when the screen opens again.
@MainActor
@Observable
final class TrainingSync<Draft: SessionDraft> {
    private(set) var isSending = false
    private var savedKey: UUID?
    private var savedRevision = 0
    private var savedId: UUID?
    /// An instance without the route.
    private var savesWholeOn: String?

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
        savedKey == progress.key && savedRevision >= progress.revision
    }

    /// The session on the instance, once any state of it was saved there.
    func savedId(of progress: TrainingProgress) -> UUID? {
        savedKey == progress.key ? savedId : nil
    }

    /// Sends what `current` says once it is this send's turn; nil means there is nothing any more.
    func push(using service: any ActivityService, current: @MainActor () -> Draft?) async -> TrainingSendOutcome {
        while let sending {
            _ = await sending.value
        }
        guard let draft = current(), !isSaved(TrainingProgress(draft)) else {
            return .saved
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
        switch await push(using: service, current: current) {
        case .saved:
            return nil
        case .failed(let error):
            return error
        case .noRoute:
            guard let draft = current() else {
                return nil
            }
            do {
                try await draft.saveWhole(using: service)
                store.clear(draft.clientRequestId, instance: service.cacheIdentity)
                return nil
            } catch {
                return error
            }
        }
    }

    /// Tells the instance about discarded sessions. One it could not be told about stays for the next time.
    func sendThrownAway(using service: any ActivityService, reader: MarkReader) async {
        let instance = service.cacheIdentity
        for key in store.thrownAway(Draft.kind, instance: instance, reader: reader) {
            do {
                try await service.throwAwayTraining(Draft.kind, key: key)
            } catch APIError.status(404), APIError.status(405) {
                // Older than the route: no set of it was saved there.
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
            (savedKey, savedRevision, savedId) = (key, request.revision, id)
            return .saved
        } catch APIError.status(404) where !wasSaved(key, instance), APIError.status(405) where !wasSaved(key, instance) {
            savesWholeOn = instance
            return .noRoute
        } catch {
            return .failed(error)
        }
    }

    /// A session the instance has in part is never posted whole: it would answer with that part and drop the rest.
    private func wasSaved(_ key: UUID, _ instance: String) -> Bool {
        savedKey == key || store.savedId(key, instance: instance) != nil
    }
}
