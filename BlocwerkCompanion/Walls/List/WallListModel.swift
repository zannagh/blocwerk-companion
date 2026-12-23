import Foundation
import Observation

/// The wall list: loads the cards from the source and says why when it cannot.
@MainActor
@Observable
final class WallListModel {
    private(set) var state = WallListState.loading
    /// The source the shown cards came from; another one (an instance switch) starts from "Loading..." again.
    private var shownIdentity: String?
    /// The source whose walls were read ahead once this session.
    private var prefetched: String?

    func load(from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see your walls.")
            return
        }
        if case .failed = state {
            state = .loading
        } else if shownIdentity != source.cacheIdentity {
            state = .loading
        }
        shownIdentity = source.cacheIdentity
        do {
            let list = try await source.wallList()
            state = .loaded(list)
            if list.savedAt == nil {
                await prefetch(list.walls, from: source)
            }
        } catch is CancellationError {
            return
        } catch {
            state = .failed(Self.message(for: error))
        }
    }

    /// Reads every wall once, so its documents are on the iPhone when the instance cannot be reached. Documents come
    /// from disk by sha, so a wall that did not change costs its index and marks. Its index also names the photos that
    /// must leave this iPhone (`RemovedPhotos`), so when the list goes away before the last wall, the next load reads on.
    private func prefetch(_ walls: [WallSummary], from source: any WallDataSource) async {
        guard prefetched != source.cacheIdentity else {
            return
        }
        prefetched = source.cacheIdentity
        for wall in walls where !Task.isCancelled {
            _ = try? await source.wall(wall.id)
        }
        if Task.isCancelled, prefetched == source.cacheIdentity {
            prefetched = nil
        }
    }

    static func message(for error: any Error) -> String {
        if let known = error as? WallDataError {
            return known.errorDescription ?? "The walls could not be loaded."
        }
        if error is DecodingError {
            return "The instance sent walls this app cannot read. Update the app."
        }
        return "The walls could not be loaded. Check your connection and try again."
    }
}
