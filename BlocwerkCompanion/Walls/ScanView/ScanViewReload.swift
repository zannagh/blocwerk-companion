import Foundation

/// Asks for the scan view again when a tile it names is gone (404): the document is older than its files, so the zoom
/// could not recover until the wall view opened again. Once per wall visit, so tiles that stay missing never loop.
@MainActor
final class ScanViewReload {
    private var hasReloaded = false
    private var reload: Task<Void, Never>?

    /// Runs `load` the first time a tile is missing since the last `reset`.
    func tileMissing(_ load: @escaping @MainActor @Sendable () async -> Void) {
        guard !hasReloaded else {
            return
        }
        hasReloaded = true
        reload = Task { await load() }
    }

    /// A new wall visit: the next missing tile reloads again.
    func reset() {
        reload?.cancel()
        reload = nil
        hasReloaded = false
    }

    /// Waits for the reload under way, if any (tests).
    func idle() async {
        await reload?.value
    }
}
