import Foundation

/// Reads documents captured from a local instance (the `bwfx-*` files, debug builds only). Each route maps to one
/// flat file name, so the bytes are exactly what the instance served.
struct FixtureWallDataSource: DocumentWallDataSource {
    var bundle: Bundle = .main
    /// Debug screenshots of the offline state: every read reports it was saved at this time.
    var savedAt: Date?
    /// The demo wall in UI tests: only this wall is listed, and the reader may only look.
    var readOnlyWall: UUID?
    /// A signed-in reader with no wall yet, in UI tests: the list is empty, the walls still open.
    var hidesWalls = false

    func wallList() async throws -> WallList {
        let walls = hidesWalls ? [] : try await wallSummaries().filter { readOnlyWall == nil || $0.id == readOnlyWall }
        return WallList(walls: walls, savedAt: savedAt)
    }

    var isReadOnly: Bool {
        readOnlyWall != nil
    }

    /// A product's picture, where the fixtures have one.
    func holdProductImage(_ id: UUID) async throws -> Data? {
        bundle.url(forResource: "bwfx-product-\(WallPaths.id(id)).png", withExtension: nil).flatMap { try? Data(contentsOf: $0) }
    }

    /// The captured walls have no linked holds.
    func facts(_ id: UUID) async -> WallFacts {
        WallFacts(isGuest: false, linkPairs: [])
    }

    func gradeDisputes(_ wallId: UUID) async -> [GradeDispute] {
        DebugLaunch.disputesSample
    }

    func wall(_ id: UUID) async throws -> WallData {
        var data = try await readWall(id)
        data.savedAt = savedAt
        return data
    }

    var cacheIdentity: String {
        readOnlyWall == nil ? "fixtures" : "demo-fixtures"
    }

    /// The captured galleries are empty; the screenshots get a sample made of the captured photos.
    func gallery(_ wallId: UUID) async throws -> GalleryDocument? {
        let stored = try await readGallery(wallId)
        guard let stored, stored.images.isEmpty else {
            return stored
        }
        return GalleryDocument(v: stored.v, wallId: wallId, images: sampleImages())
    }

    /// The sample as the web's tiles: one current photo and earlier ones among the snapshots.
    func galleryPage(_ wallId: UUID, skip: Int, take: Int) async throws -> [GalleryDocumentImage]? {
        let tiles = sampleImages().enumerated().map { offset, image in
            var tile = image
            tile.source = offset == 1 ? .wallPhoto : offset >= 5 ? .resetPhoto : .uploaded
            return tile
        }
        return Array(tiles.dropFirst(skip).prefix(take))
    }

    private func sampleImages() -> [GalleryDocumentImage] {
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: bundle.bundlePath)) ?? []).sorted()
        let shas = names.filter { $0.hasPrefix("bwfx-a-") && $0.hasSuffix("-640.jpg") }
            .map { String($0.dropFirst(7).dropLast(8)) }
        return shas.prefix(8).enumerated().map { offset, sha in
            GalleryDocumentImage(
                id: UUID(), sha: sha, type: "image/jpeg", bytes: 120_000, caption: offset == 0 ? "Evening session" : nil,
                capturedAt: Date(timeIntervalSince1970: 1_795_000_000 - Double(offset) * 86_400 * 9))
        }
    }

    /// The captured walls are what a device would have saved.
    func savedWallCount() -> Int {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: bundle.bundlePath)) ?? []
        return names.count { $0.hasPrefix("bwfx-docs-") }
    }

    func fetch(_ path: String) async throws -> Data? {
        guard let name = Self.fileName(for: path), let url = bundle.url(forResource: name, withExtension: nil) else {
            return nil
        }
        return try Data(contentsOf: url)
    }

    /// The fixture file of a route: `bwfx-cache-summary.json`, `bwfx-docs-{w}.json`, `bwfx-{kind}-{sha}.json`,
    /// `bwfx-mine-{w}.json` (captured from the cookie route `/api/me/walls/{w}/mine`, the same handler as the
    /// device key's `/api/v1/me/walls/{w}/mine`), `bwfx-a-{sha}-{width}.jpg`, `bwfx-scan-view-{w}.json` or
    /// `bwfx-file-{sha}` (a scan file's original bytes).
    static func fileName(for path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        switch parts.count {
        case 3 where parts == ["api", "me", "cache-summary"]:
            return "bwfx-cache-summary.json"
        case 4 where parts[1] == "walls" && parts[3] == "docs":
            return "bwfx-docs-\(parts[2]).json"
        case 6 where parts[1] == "v1" && parts[5] == "mine":
            return "bwfx-mine-\(parts[4]).json"
        case 6 where parts[3] == "d":
            return "bwfx-\(parts[4])-\(parts[5]).json"
        case 6 where parts[3] == "a":
            return "bwfx-a-\(parts[4])-\(parts[5]).jpg"
        case 4 where parts[1] == "walls" && parts[3] == "scan-view":
            return "bwfx-scan-view-\(parts[2]).json"
        case 5 where parts[3] == "a":
            return "bwfx-file-\(parts[4])"
        default:
            return nil
        }
    }
}
