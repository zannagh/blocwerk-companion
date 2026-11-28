import Foundation
import Observation

/// A boulder's beta strip: loads the clips; a boulder whose clips the instance cannot list shows no strip.
@MainActor
@Observable
final class BetaVideosModel {
    private(set) var state = ActivityLoadState<[BetaVideo]?>.loading

    var videos: [BetaVideo] {
        if case .loaded(let videos?) = state {
            return videos
        }
        return []
    }

    var isAvailable: Bool {
        if case .loaded(let videos) = state {
            return videos != nil
        }
        return false
    }

    func load(wallId: UUID, boulderId: UUID, from service: (any BetaVideoService)?) async {
        guard let service else {
            state = .loaded(nil)
            return
        }
        do {
            state = .loaded(try await service.videos(wallId: wallId, boulderId: boulderId))
        } catch is CancellationError {
            return
        } catch {
            // The rest of the boulder page works without the strip.
            state = .loaded(nil)
        }
    }
}
