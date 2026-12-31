import Foundation
import Observation

/// The page's list and its answers.
@MainActor
@Observable
final class AttentionModel {
    enum State: Equatable {
        case loading
        case loaded(AttentionList)
        /// The instance has no such page.
        case unavailable
        case failed
    }

    static let gone = "This is gone already."
    static let failed = "That didn't work. The list shows what still waits."

    private(set) var state = State.loading
    /// Why the last answer did not count.
    private(set) var message: String?
    /// The entry that answer was for.
    private(set) var failedEntry: String?
    private(set) var isBusy = false
    private let service: any AttentionService

    init(service: any AttentionService) {
        self.service = service
    }

    var list: AttentionList? {
        if case .loaded(let list) = state {
            list
        } else {
            nil
        }
    }

    func load() async {
        do {
            state = try await service.list().map(State.loaded) ?? .unavailable
        } catch {
            if list == nil {
                state = .failed
            }
        }
    }

    func answer(_ entry: AttentionEntry, _ answer: AttentionAnswer) async {
        guard !isBusy else {
            return
        }
        isBusy = true
        defer { isBusy = false }
        (message, failedEntry) = (nil, nil)
        do {
            try await service.answer(entry, answer)
        } catch APIError.rejected(let sentence) {
            message = sentence
        } catch APIError.status(404) {
            message = Self.gone
        } catch {
            message = Self.failed
        }
        failedEntry = message == nil ? nil : entry.id
        await load()
    }
}
