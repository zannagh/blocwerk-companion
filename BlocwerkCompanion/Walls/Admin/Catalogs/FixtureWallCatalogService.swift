import Foundation

/// Sample styles and hold types for screenshots (`-bwWallFixtures YES`); changes stay in memory.
actor FixtureWallCatalogService: WallCatalogService {
    static let shared = FixtureWallCatalogService()

    private var own: [WallCatalogKind: [WallCatalogEntry]] = [
        .styles: [
            WallCatalogEntry(flag: 1 << 16, name: "Roof", hidden: false, own: true),
            WallCatalogEntry(flag: 1 << 17, name: "Comp", hidden: true, own: true),
        ],
        .holdTypes: [WallCatalogEntry(flag: 1 << 16, name: "Gaston", hidden: false, own: true)],
    ]

    func catalog(_ kind: WallCatalogKind, wallId: UUID) async throws -> WallCatalog? {
        answer(kind)
    }

    func add(_ kind: WallCatalogKind, wallId: UUID, name: String) async throws -> WallCatalog {
        try refuseTaken(name, kind)
        let count = own[kind, default: []].count
        own[kind, default: []].append(WallCatalogEntry(flag: 1 << (16 + count), name: name, hidden: false, own: true))
        return answer(kind)
    }

    func change(_ kind: WallCatalogKind, wallId: UUID, flag: Int, _ change: WallCatalogChange) async throws -> WallCatalog {
        guard let index = own[kind]?.firstIndex(where: { $0.flag == flag }) else {
            throw APIError.status(404)
        }
        if let name = change.name {
            try refuseTaken(name, kind)
            own[kind]?[index].name = name
        }
        if let hidden = change.hidden {
            own[kind]?[index].hidden = hidden
        }
        return answer(kind)
    }

    private func refuseTaken(_ name: String, _ kind: WallCatalogKind) throws {
        if own[kind, default: []].contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) {
            let noun = kind == .styles ? "style" : "hold type"
            throw APIError.rejected(message: "There is already a \(noun) called \(name).")
        }
    }

    private func answer(_ kind: WallCatalogKind) -> WallCatalog {
        let entries = own[kind, default: []]
        return WallCatalog(entries: entries, canAdd: 15 - entries.count)
    }
}
