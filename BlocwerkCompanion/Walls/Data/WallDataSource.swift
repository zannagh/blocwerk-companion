import Foundation

/// Where the wall screens read their data: the offline client's content-addressed documents, from a Blocwerk
/// instance (`HTTPWallDataSource`) or from captured fixtures (`FixtureWallDataSource`).
protocol WallDataSource: Sendable {
    /// Which cache this source's photos go to, and what a screen reloads on when it changes (the instance).
    var cacheIdentity: String { get }

    /// The reader's walls as cards, by name.
    func wallSummaries() async throws -> [WallSummary]

    /// One wall's documents and the reader's own marks on it.
    func wall(_ id: UUID) async throws -> WallData

    /// The wall's member count and, for an editor, its cross-panel link state; unknown parts are nil.
    func facts(_ id: UUID) async -> WallFacts

    /// A photo rendition (`/a/{sha}/{width}`), as stored bytes.
    func image(wallId: UUID, sha: String, width: Int) async throws -> Data
}

extension WallDataSource {
    func facts(_ id: UUID) async -> WallFacts {
        .unknown
    }
}
