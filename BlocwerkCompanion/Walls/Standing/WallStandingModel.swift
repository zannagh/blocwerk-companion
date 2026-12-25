import Foundation
import Observation

/// Where one wall's first photo and 3D scan stand, read while the page shows and again as long as there is a line.
@MainActor
@Observable
final class WallStandingModel {
    static let every = Duration.seconds(10)

    let wallId: UUID
    private(set) var standing: WallPageStanding?
    /// The instance has no such lines for this reader (403, 404): nothing is asked again.
    private(set) var isOver = false
    /// Why the hold search was not started again.
    private(set) var failure: String?
    private(set) var isRetrying = false
    /// Waits between two reads (tests pass a quicker one).
    @ObservationIgnored var pause: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    @ObservationIgnored private let service: any WallStandingService
    @ObservationIgnored private let reload: @MainActor () async -> Void

    init(wallId: UUID, service: any WallStandingService, reload: @escaping @MainActor () async -> Void) {
        self.wallId = wallId
        self.service = service
        self.reload = reload
    }

    /// One read. A failed one (offline) keeps what is shown.
    func refresh() async {
        guard !isOver else {
            return
        }
        let next: WallPageStanding?
        do {
            next = try await service.standing(wallId: wallId)
        } catch {
            return
        }
        guard let next else {
            isOver = true
            standing = nil
            return
        }
        let before = standing
        standing = next
        if next.hasNews(since: before) {
            await reload()
        }
    }

    /// Reads, and goes on reading while there is a line or no read has worked yet; ends with the task (the page leaving).
    func follow() async {
        failure = nil
        await refresh()
        while !isOver, standing?.isEmpty != true {
            do {
                try await pause(Self.every)
            } catch {
                return
            }
            await refresh()
        }
    }

    func retryPhoto() async {
        guard !isRetrying, !isOver else {
            return
        }
        isRetrying = true
        defer { isRetrying = false }
        failure = nil
        do {
            try await service.retryPhoto(wallId: wallId)
        } catch APIError.rejected(let message) {
            failure = message
        } catch {
            failure = "It could not be started. Try again."
        }
        await refresh()
    }
}
