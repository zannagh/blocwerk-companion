import Foundation

/// Sample earlier photos for screenshots (`-bwWallFixtures YES`), shown with pictures of the sample wall; a removal
/// stays in memory.
actor FixtureEarlierPhotoService: EarlierPhotoService {
    static let shared = FixtureEarlierPhotoService()

    private var all: [EarlierPhoto]?
    private let source = FixtureWallDataSource()

    func photos(wallId: UUID) async throws -> [EarlierPhoto]? {
        if let all {
            return all
        }
        let shas = (try? await source.wall(wallId))?.wall.panels.compactMap(\.sha) ?? []
        let ofGallery = (try? await source.galleryPage(wallId, skip: 0, take: 24))?.first { $0.kind == .resetPhoto }?.sha
        let made = [
            sample("Left panel", 4, days: 3, shas.first, endsUndo: true),
            sample("Right panel", 4, days: 3, shas.last, isTodays: true),
            sample("Left panel", 3, days: 80, shas.last),
            sample("Right panel", 3, days: 80, nil, removed: true),
            sample("Whole wall", 2, days: 200, ofGallery, endsUndo: true),
        ]
        all = made
        return made
    }

    func remove(wallId: UUID, _ photo: EarlierPhoto) async throws -> EarlierPhotoRemoval {
        all = all?.map { $0.id == photo.id ? Self.removed($0) : $0 }
        return EarlierPhotoRemoval(scanOriginalStays: false)
    }

    private static func removed(_ photo: EarlierPhoto) -> EarlierPhoto {
        EarlierPhoto(
            kind: photo.kind, id: photo.id, position: photo.position, replacedBy: photo.replacedBy, until: photo.until, sha: nil,
            removedAt: .now, removedBy: "Alex Climber", isTodays: false, endsUndoOf: nil)
    }

    private func sample(
        _ position: String, _ version: Int, days: Double, _ sha: String?, isTodays: Bool = false, endsUndo: Bool = false,
        removed: Bool = false
    ) -> EarlierPhoto {
        EarlierPhoto(
            kind: "panel", id: UUID(), position: position, replacedBy: version, until: .now.addingTimeInterval(-86_400 * days),
            sha: sha, removedAt: removed ? .now.addingTimeInterval(-86_400) : nil, removedBy: removed ? "Alex Climber" : nil,
            isTodays: isTodays, endsUndoOf: endsUndo ? .now.addingTimeInterval(86_400 * 4) : nil)
    }
}
