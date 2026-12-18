import Foundation

/// A source that reads the documents by path. Both sources share this logic; they differ only in `fetch`.
protocol DocumentWallDataSource: WallDataSource {
    /// Visitor documents can contain skeletons with no comment body.
    func decodeComments(_ data: Data) throws -> CommentsDocument

    /// The body at `path`, or nil when the instance has nothing there (404).
    func fetch(_ path: String) async throws -> Data?
    /// The last body kept for a route that is asked again on every read (the scan view), or nil.
    func savedCopy(_ path: String) -> Data?
    /// The body at such a route, asked again against the kept one.
    func revalidate(_ path: String) async throws -> Data?
}

extension DocumentWallDataSource {
    func decodeComments(_ data: Data) throws -> CommentsDocument {
        try DocumentDecoder.decode(CommentsDocument.self, from: data)
    }

    func savedCopy(_ path: String) -> Data? {
        nil
    }

    func revalidate(_ path: String) async throws -> Data? {
        try await fetch(path)
    }

    /// The walls from the offline client's cache summary, each card read from its documents, by name.
    func wallSummaries() async throws -> [WallSummary] {
        let summary: CacheSummary = try await decoded(WallPaths.cacheSummary)
        let cards = try await withThrowingTaskGroup(of: WallSummary?.self) { group in
            for wallId in summary.walls {
                group.addTask { try await self.summary(of: wallId) }
            }
            var cards: [WallSummary] = []
            for try await card in group {
                if let card {
                    cards.append(card)
                }
            }
            return cards
        }
        return cards.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func wall(_ id: UUID) async throws -> WallData {
        try await readWall(id)
    }

    /// The index, the documents it names and the reader's marks.
    func readWall(_ id: UUID) async throws -> WallData {
        let index: DataDocumentIndex = try await decoded(WallPaths.index(id))
        async let holds: HoldsDocument? = optional(id, .holds, in: index)
        async let boulders: BouldersDocument? = optional(id, .boulders, in: index)
        async let comments = readComments(id, in: index)
        async let mine = mineDocument(id)
        guard let wall: WallDocument = try await optional(id, .wall, in: index) else {
            throw WallDataError.notFound(WallPaths.index(id))
        }
        let marks = await mine
        return try await WallData(
            wall: wall, holds: holds, boulders: boulders, comments: comments,
            mine: marks.map(MineMarks.init(document:)) ?? .none, hasMarks: marks != nil, cursor: index.cursor)
    }

    func gallery(_ wallId: UUID) async throws -> GalleryDocument? {
        try await readGallery(wallId)
    }

    func readGallery(_ wallId: UUID) async throws -> GalleryDocument? {
        let index: DataDocumentIndex = try await decoded(WallPaths.index(wallId))
        return try await optional(wallId, .gallery, in: index)
    }

    func image(wallId: UUID, sha: String, width: Int) async throws -> Data {
        let path = WallPaths.asset(wallId, sha: sha, width: width)
        guard WallPaths.isSha(sha), let data = try await fetch(path) else {
            throw WallDataError.notFound(path)
        }
        return data
    }

    /// A card from the wall and boulders documents only; nil without a wall document.
    private func summary(of wallId: UUID) async throws -> WallSummary? {
        guard let index: DataDocumentIndex = try? await decoded(WallPaths.index(wallId)),
              let wall: WallDocument = try await optional(wallId, .wall, in: index)
        else {
            return nil
        }
        let boulders: BouldersDocument? = try await optional(wallId, .boulders, in: index)
        return WallSummary(wall: wall, boulders: boulders)
    }

    private func optional<T: Decodable>(
        _ wallId: UUID, _ kind: DataDocumentKind, in index: DataDocumentIndex
    ) async throws -> T? {
        guard let sha = index.sha(of: kind) else {
            return nil
        }
        return try await fetch(WallPaths.document(wallId, kind: kind, sha: sha))
            .map { try DocumentDecoder.decode(T.self, from: $0) }
    }

    private func readComments(_ id: UUID, in index: DataDocumentIndex) async throws -> CommentsDocument? {
        guard let sha = index.sha(of: .comments) else {
            return nil
        }
        let path = WallPaths.document(id, kind: .comments, sha: sha)
        return try await fetch(path).map(decodeComments)
    }

    private func mineDocument(_ wallId: UUID) async -> MineDocument? {
        // Marks are the reader's own extra: a wall still shows without them.
        guard let data = try? await fetch(WallPaths.mine(wallId)) else {
            return nil
        }
        return try? DocumentDecoder.decode(MineDocument.self, from: data)
    }

    private func decoded<T: Decodable>(_ path: String) async throws -> T {
        guard let data = try await fetch(path) else {
            throw WallDataError.notFound(path)
        }
        return try DocumentDecoder.decode(T.self, from: data)
    }
}
