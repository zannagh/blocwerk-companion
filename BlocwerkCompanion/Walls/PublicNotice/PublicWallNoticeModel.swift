import Foundation
import Observation

/// The notice on the Walls tab. It belongs to the key it was read with (`owner`): another sign-in or instance neither
/// sees it nor answers it. "Got it" is sent at once or not at all, never queued.
@MainActor
@Observable
final class PublicWallNoticeModel {
    private(set) var isClosing = false
    private(set) var hasFailed = false
    private var owner: String?
    private var shown: PublicWallNotice?
    /// The service that read `shown`, so the answer goes back with the same key.
    private var reader: (any PublicWallNoticeService)?
    /// Counts reads and answers: a read from before "Got it" must not bring the closed notice back.
    @ObservationIgnored private var generation = 0

    func notice(for owner: String?) -> PublicWallNotice? {
        owner == self.owner ? shown : nil
    }

    func load(from service: (any PublicWallNoticeService)?, owner: String?) async {
        if owner != self.owner {
            self.owner = owner
            shown = nil
            reader = nil
            isClosing = false
            hasFailed = false
        }
        guard owner != nil, let service else {
            return
        }
        generation += 1
        let asked = generation
        // A read that fails changes nothing: the next one asks again.
        do {
            let answer = try await service.notice()
            if owner == self.owner, asked == generation {
                shown = answer
                reader = service
            }
        } catch {
            return
        }
    }

    /// Only for a tap on "Got it" below the text.
    func close(for owner: String?) async {
        guard !isClosing, let notice = notice(for: owner), let reader else {
            return
        }
        isClosing = true
        generation += 1
        hasFailed = false
        var failed = false
        do {
            try await reader.markSeen(asOf: notice.asOf)
        } catch {
            failed = true
        }
        // Another account meanwhile: its notice is not this answer's business.
        guard owner == self.owner else {
            return
        }
        isClosing = false
        hasFailed = failed
        if !failed {
            generation += 1
            shown = nil
        }
    }
}
