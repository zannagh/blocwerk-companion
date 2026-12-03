import Foundation
@testable import Blocwerk

/// A source with one wall, online or saved.
struct PanelWallSource: WallDataSource {
    let document: WallDocument
    var savedAt: Date?
    let cacheIdentity = "panel-tests-\(UUID().uuidString)"

    func wallSummaries() async throws -> [WallSummary] {
        []
    }

    func wall(_ id: UUID) async throws -> WallData {
        var data = WallData(wall: document, holds: nil, boulders: nil, comments: nil, mine: .none)
        data.savedAt = savedAt
        return data
    }

    func image(wallId: UUID, sha: String, width: Int) async throws -> Data {
        PanelPhotoSupport.jpeg(.blue)
    }
}
