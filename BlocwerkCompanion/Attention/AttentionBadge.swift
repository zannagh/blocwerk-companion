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

    /// Reads at most every two minutes for the same person. A failed read keeps what is shown.
    func refresh(_ service: (any AttentionService)?, owner: String?, now: Date = .now) async {
        if owner != self.owner {
            (self.owner, count, readAt) = (owner, nil, nil)
        }
        guard let service, owner != nil else {
            count = nil
            return
        }
        if let readAt, now.timeIntervalSince(readAt) < Self.fresh {
            return
        }
        readAt = now
        guard let answer = try? await service.count() else {
            return
        }
        if owner == self.owner {
            count = answer
        }
    }

    /// Takes what the page itself just read.
    func take(_ count: Int?, now: Date = .now) {
        (self.count, readAt) = (count, now)
    }

    static func label(_ count: Int) -> String {
        count > 99 ? "99+" : "\(count)"
    }
}
