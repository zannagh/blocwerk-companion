@testable import Blocwerk

/// A notice whose reads can be held back until the test lets them go.
actor SlowNoticeService: PublicWallNoticeService {
    private let answer: PublicWallNotice
    private var holds = false
    private var held: CheckedContinuation<Void, Never>?
    private var watcher: CheckedContinuation<Void, Never>?

    init(notice: PublicWallNotice) {
        answer = notice
    }

    func notice() async throws -> PublicWallNotice? {
        if holds {
            await withCheckedContinuation { continuation in
                held = continuation
                watcher?.resume()
                watcher = nil
            }
        }
        return answer
    }

    func markSeen(asOf: String) async throws {}

    func holdReads() {
        holds = true
    }

    func waitForHeldRead() async {
        guard held == nil else {
            return
        }
        await withCheckedContinuation { watcher = $0 }
    }

    func release() {
        holds = false
        held?.resume()
        held = nil
    }
}
