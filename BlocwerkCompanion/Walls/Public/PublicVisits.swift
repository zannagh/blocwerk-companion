import Foundation

/// One visit to a public wall: the opaque text the server issued and when it stops opening anything.
struct PublicVisit: Decodable, Equatable, Sendable {
    let visit: String
    let expiresAt: Date
}

/// The visits of this app run, one per opened boulder, in memory only (never on disk). A visit is renewed when it has
/// expired; two sections asking at once for the same boulder share one request.
actor PublicVisits {
    /// Asked again this long before the server's expiry, so a visit does not end between two requests.
    static let margin: TimeInterval = 60

    private var kept: [UUID: PublicVisit] = [:]
    private var opening: [UUID: Task<PublicVisit?, Never>] = [:]

    func expiry(of boulder: UUID) -> Date? {
        kept[boulder]?.expiresAt
    }

    func visit(
        for boulder: UUID, now: Date, open: @escaping @Sendable () async -> PublicVisit?
    ) async -> PublicVisit? {
        if let visit = kept[boulder], visit.expiresAt.timeIntervalSince(now) > Self.margin {
            return visit
        }
        if let task = opening[boulder] {
            return await task.value
        }
        let task = Task { await open() }
        opening[boulder] = task
        let visit = await task.value
        opening[boulder] = nil
        kept[boulder] = visit
        return visit
    }
}
