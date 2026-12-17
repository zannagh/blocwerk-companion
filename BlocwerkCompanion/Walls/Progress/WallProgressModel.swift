import Foundation
import Observation

/// The set-up progress of one wall, read while it is shown: asked again every few seconds while a job is active, and
/// every half minute otherwise, so a job queued meanwhile shows. Wall admins only; for anyone else the route answers
/// 403/404 and nothing is shown.
@MainActor
@Observable
final class WallProgressModel {
    static let activeSeconds: UInt64 = 5
    static let idleSeconds: UInt64 = 30

    let wallId: UUID
    private(set) var progress: OnboardingProgress?
    /// The instance refused (403: not an admin, 404: unknown wall or no such route): nothing is asked again.
    private(set) var isRefused = false
    @ObservationIgnored private let read: @Sendable (UUID) async throws -> JobProgressSnapshot

    init(wallId: UUID, read: @escaping @Sendable (UUID) async throws -> JobProgressSnapshot) {
        self.wallId = wallId
        self.read = read
    }

    convenience init(wallId: UUID, client: APIClient) {
        self.init(wallId: wallId) { try await client.getDocument(WallPaths.progress($0), as: JobProgressSnapshot.self) }
    }

    /// One read. A refusal ends it for good and clears what was shown; any other failed read (offline) keeps what was
    /// shown and says nothing.
    func refresh() async {
        let snapshot: JobProgressSnapshot
        do {
            snapshot = try await read(wallId)
        } catch let error as APIError where error == .status(403) || error == .status(404) {
            isRefused = true
            progress = nil
            return
        } catch {
            return
        }
        let next = OnboardingProgress(snapshot)
        progress = next.isEmpty ? nil : next
    }

    /// Reads, and goes on reading; ends with the task (the page leaving).
    func follow() async {
        await refresh()
        while !Task.isCancelled, !isRefused {
            let seconds = progress == nil ? Self.idleSeconds : Self.activeSeconds
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            if Task.isCancelled {
                return
            }
            await refresh()
        }
    }
}
