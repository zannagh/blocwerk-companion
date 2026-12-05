import Foundation
import Observation

/// Asks the instance for a viewer URL for this wall (and boulder) and keeps it while it is fresh. A URL that
/// expired before the page used it is asked for again on Try again or on coming back to the screen.
@MainActor
@Observable
final class View3DModel {
    let wallId: UUID
    let boulderId: UUID?
    private(set) var state = View3DState.loading
    private let now: () -> Date

    init(wallId: UUID, boulderId: UUID?, now: @escaping () -> Date = Date.init) {
        self.wallId = wallId
        self.boulderId = boulderId
        self.now = now
    }

    func load(from service: (any View3DService)?) async {
        if case .ready(let session) = state, session.isFresh(at: now()) {
            return
        }
        guard let service else {
            state = .failed("Choose an instance first.")
            return
        }
        state = .loading
        do {
            state = .ready(try await service.session(wallId, boulderId: boulderId))
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    /// The web page failed to load (or its URL lapsed): show why, and let Try again ask for a new URL.
    func pageFailed(_ message: String) {
        state = .failed(message)
    }

    static func message(for error: any Error) -> String {
        switch error {
        case let error as View3DError:
            error.errorDescription ?? "The 3D view could not be opened."
        case APIError.status(404):
            "This instance does not open the 3D view in the app yet, or the wall is not yours to see."
        case APIError.status(409):
            View3DStatus.noGeometry.message
        case APIError.status(let code):
            "The instance refused the 3D view (\(code))."
        case APIError.unauthorized:
            "This device was signed out. Sign in again."
        case APIError.rateLimited:
            "Too many requests. Try again in a moment."
        default:
            View3DError.offline.errorDescription ?? ""
        }
    }
}
