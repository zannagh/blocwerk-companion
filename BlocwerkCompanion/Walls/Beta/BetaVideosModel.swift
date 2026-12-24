import Foundation
import Observation

/// A boulder's beta strip: loads the clips; a boulder whose clips the instance cannot list shows no strip.
@MainActor
@Observable
final class BetaVideosModel {
    private(set) var state = ActivityLoadState<[BetaVideo]?>.loading

    var failure: String? {
        if case .failed(let message) = state {
            return message
        }
        return nil
    }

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

    func load(at place: BoulderPlace, boulderId: UUID, from service: (any BetaVideoService)?) async {
        guard let service else {
            state = .loaded(nil)
            return
        }
        do {
            state = .loaded(try await service.videos(at: place, boulderId: boulderId))
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            // The rest of the boulder page works without the strip, which says it could not load and offers a retry.
            state = .failed("The beta videos could not be loaded. Check your connection and try again.")
        }
    }
}
