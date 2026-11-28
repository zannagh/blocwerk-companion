import Foundation
import Observation

/// Loads the read-only security card. A missing route (an older instance) is a state of its own, so the card can fall
/// back to the plain link to the web.
@MainActor
@Observable
final class AccountSecurityModel {
    enum Phase: Equatable {
        case loading
        case loaded(AccountSecurity)
        case unavailable
        case failed(String)
    }

    private(set) var phase = Phase.loading

    private let service: any ProfileService

    init(service: any ProfileService) {
        self.service = service
    }

    func load() async {
        do {
            phase = .loaded(try await service.security())
        } catch is CancellationError {
            return
        } catch APIError.status(404) {
            phase = .unavailable
        } catch {
            phase = .failed(ProfileViewModel.message(for: error))
        }
    }
}
