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

    /// The wall's disputed grades, for the marks in its list; none for a reader without an account.
    func gradeDisputes(_ wallId: UUID) async -> [GradeDispute]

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

    /// The picture a wall shows of its own (`wallImageSha`, contract 1.25.0).
    func holdProductImage(_ id: UUID, wallId: UUID, version: String) async throws -> Data?

    /// Reads and keeps the products' 3D shapes; nil where the reader is not signed in, and then none is offered.
    var productModels: ProductModelLoader? { get }

    /// Whether the wall shows its own version of the product; false where nobody can say.
    func showsOwnVersion(of productId: UUID, wallId: UUID) async -> Bool?

    /// Whether the reader may only look (a share link, the demo wall): every write control becomes "Sign in to …".
    var isReadOnly: Bool { get }

    /// The instance reads behind this source, for the services beside it (members, activity, admin); nil over the
    /// fixtures, where the stubs answer. A share-token source gives its own, which carries no key, so those services
    /// are refused by the instance rather than answered by a stub.
    var instanceSource: HTTPWallDataSource? { get }

    /// What the services beside this source (admin, boulder actions, 3D) are kept by: its cache identity, and for a
    /// share-token source also its wall and token, so a new token or demo wall gets services with the new one.
    var serviceIdentity: String { get }
}

extension WallDataSource {
    func wallList() async throws -> WallList {
        WallList(walls: try await wallSummaries())
    }

    func savedWallCount() -> Int {
        0
    }

    func clearSaved() {}

    func gradeDisputes(_ wallId: UUID) async -> [GradeDispute] {
        []
    }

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

    func holdProductImage(_ id: UUID, wallId: UUID, version: String) async throws -> Data? {
        nil
    }

    func showsOwnVersion(of productId: UUID, wallId: UUID) async -> Bool? {
        false
    }

    var isReadOnly: Bool {
        false
    }

    var productModels: ProductModelLoader? {
        nil
    }

    var instanceSource: HTTPWallDataSource? {
        self as? HTTPWallDataSource
    }

    var serviceIdentity: String {
        cacheIdentity
    }
}
