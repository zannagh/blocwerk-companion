import Foundation
import Observation

/// The count on Profile. Nil while nothing is known: signed out, or an instance without the route.
@MainActor
@Observable
final class AttentionBadge {
    static let fresh: TimeInterval = 120

    private(set) var count: Int?
    @ObservationIgnored private var owner: String?
    @ObservationIgnored private var readAt: Date?

    /// Empties the count at once for another person or instance, before anything is read.
    func follow(_ owner: String?) {
        if owner != self.owner {
            (self.owner, count, readAt) = (owner, nil, nil)
        }
    }

    /// Reads at most every two minutes for the same person. A failed read keeps what is shown; an instance that
    /// refuses or has no such route empties it.
    func refresh(_ service: (any AttentionService)?, owner: String?, now: Date = .now) async {
        follow(owner)
        guard let service, owner != nil else {
            count = nil
            return
        }
        if let readAt, now.timeIntervalSince(readAt) < Self.fresh {
            return
        }
        do {
            let answer = try await service.count()
            if owner == self.owner {
                (count, readAt) = (answer, now)
            }
        } catch {}
    }

    /// Takes what the page itself just read, unless that was for somebody who is gone by now.
    func take(_ count: Int?, owner: String?, now: Date = .now) {
        if owner == self.owner {
            (self.count, readAt) = (count, now)
        }
    }

    static func label(_ count: Int) -> String {
        count > 99 ? "99+" : "\(count)"
    }
}
