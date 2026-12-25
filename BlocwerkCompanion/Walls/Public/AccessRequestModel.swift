import Foundation
import Observation

/// The requester's own state for one public wall. With no client (a reader who is signed out) it sends nothing.
@MainActor
@Observable
final class AccessRequestModel {
    enum Load: Equatable {
        case idle
        case loading
        case loaded(AccessPhase)
        /// No such route for this wall: nothing is offered.
        case unavailable
        case failed
    }

    let wallId: UUID
    private let api: AccessRequestAPI?
    private(set) var load = Load.idle
    private(set) var isSending = false
    /// The server's sentence for a refused request, or ours for a call that did not get through.
    private(set) var message: String?
    var note = ""
    var shownName = ""

    init(wallId: UUID, client: APIClient?) {
        self.wallId = wallId
        api = client.map { AccessRequestAPI(client: $0) }
    }

    var isSignedIn: Bool {
        api != nil
    }

    func refresh() async {
        guard let api else {
            return
        }
        load = .loading
        do {
            load = .loaded(try await api.phase(of: wallId))
        } catch AccessRequestFailure.unavailable, AccessRequestFailure.notFromThisDevice {
            load = .unavailable
        } catch {
            load = .failed
        }
    }

    /// True when the request was taken (the sheet can close).
    func send() async -> Bool {
        guard let api, !isSending else {
            return false
        }
        isSending = true
        message = nil
        defer { isSending = false }
        do {
            load = .loaded(try await api.request(wallId, AccessRequestBody(note: note, shownName: shownName)))
            return true
        } catch AccessRequestFailure.refused(let sentence) {
            message = sentence
        } catch AccessRequestFailure.unavailable, AccessRequestFailure.notFromThisDevice {
            load = .unavailable
        } catch {
            message = "The request could not be sent. Check your connection and try again."
        }
        return false
    }
}
