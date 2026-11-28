import Foundation
import Observation

/// A wall's member list.
@MainActor
@Observable
final class WallMembersModel {
    private(set) var state = ActivityLoadState<[WallMember]>.loading

    func load(_ wallId: UUID, from service: (any WallMembersService)?) async {
        guard let service else {
            state = .failed("Sign in to see the members.")
            return
        }
        do {
            state = .loaded(try await service.members(of: wallId))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    static func message(for error: any Error) -> String {
        if case APIError.status(let status) = error, status == 404 || status == 403 {
            return "The members are visible to wall members."
        }
        if error is DecodingError {
            return "The instance sent a member list this app cannot read. Update the app."
        }
        return "The members could not be loaded. Check your connection and try again."
    }
}
