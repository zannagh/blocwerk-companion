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
    /// The instance serves app API 1.28.0 or newer.
    var servesAccounts = false
    private var account: RequesterAccount?

    init(wallId: UUID, client: APIClient?) {
        self.wallId = wallId
        api = client.map { AccessRequestAPI(client: $0) }
    }

    /// What the form shows as seen by the admins; nil keeps the form of older servers.
    var shownAccount: RequesterAccount? {
        servesAccounts ? account : nil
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
            take(try await api.state(of: wallId))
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
            let body = AccessRequestBody(note: note, shownName: shownName, showsAccount: shownAccount != nil)
            take(try await api.request(wallId, body))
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

    private func take(_ state: AccessState) {
        load = .loaded(state.phase)
        account = state.account ?? account
    }
}
