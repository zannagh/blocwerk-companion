import Foundation

/// Where the wall screens read their data: the offline client's content-addressed documents, from a Blocwerk
/// instance (`HTTPWallDataSource`) or from captured fixtures (`FixtureWallDataSource`).
protocol WallDataSource: Sendable {
    /// Which cache this source's photos go to, and what a screen reloads on when it changes (the instance).
    var cacheIdentity: String { get }

    /// The reader's walls as cards, by name.
    func wallSummaries() async throws -> [WallSummary]

    /// The cards with where they came from: the instance, or what this iPhone saved while it cannot be reached.
    func wallList() async throws -> WallList

    /// How many walls this iPhone can show offline.
    func savedWallCount() -> Int

    /// Forgets what this iPhone saved for the source's instance.
    func clearSaved()

    /// One wall's documents and the reader's own marks on it.
    func wall(_ id: UUID) async throws -> WallData

    /// The wall's member count and, for an editor, its cross-panel link state; unknown parts are nil.
    func facts(_ id: UUID) async -> WallFacts

    /// The wall's gallery document (its stored snapshots, newest first); nil when the instance has none.
    func gallery(_ wallId: UUID) async throws -> GalleryDocument?

    /// One page of the web's gallery tiles (snapshots, current and earlier photos); nil where the source has no such
    /// route, and then the `gallery` document is shown.
    func galleryPage(_ wallId: UUID, skip: Int, take: Int) async throws -> [GalleryDocumentImage]?

    /// A photo rendition (`/a/{sha}/{width}`), as stored bytes.
    func image(wallId: UUID, sha: String, width: Int) async throws -> Data

    /// A hold product's picture (`/api/hold-products/{id}/image`); nil without one or where the source has none.
    func holdProductImage(_ id: UUID) async throws -> Data?
}

extension WallDataSource {
    func wallList() async throws -> WallList {
        WallList(walls: try await wallSummaries())
    }

    func savedWallCount() -> Int {
        0
    }

    func clearSaved() {}

    func facts(_ id: UUID) async -> WallFacts {
        .unknown
    }

    func gallery(_ wallId: UUID) async throws -> GalleryDocument? {
        nil
    }

    func galleryPage(_ wallId: UUID, skip: Int, take: Int) async throws -> [GalleryDocumentImage]? {
        nil
    }

    func holdProductImage(_ id: UUID) async throws -> Data? {
        nil
    }
}
