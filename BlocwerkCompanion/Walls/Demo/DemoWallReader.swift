import Foundation
import Observation

/// The instance's demo wall for a reader with no account: found with `DemoAPI`, read with `ShareTokenWallDataSource`.
/// The Walls tab shows it while `source` is set and no account is signed in. When and where the demo is offered (the
/// card, the banner, the switch once the reader has a wall of their own) is decided by the caller: `load` on start
/// and on a pull to refresh, `forget` once the demo is no longer shown.
@MainActor
@Observable
final class DemoWallReader {
    private(set) var state = DemoWallState.idle
    private(set) var instance: URL?

    @ObservationIgnored var memory = DemoWallMemory()
    @ObservationIgnored var session: URLSession?
    /// Where the demo's files go: the app's caches, or (tests) a folder of their own.
    @ObservationIgnored var cacheRoot: URL?
    @ObservationIgnored var memoryCaches = WallMemoryCaches.shared

    /// The demo wall's reader; nil until one is found.
    var source: ShareTokenWallDataSource? {
        guard case .ready(let demo) = state, let instance else {
            return nil
        }
        return ShareTokenWallDataSource(instance: instance, demo: demo, session: session, root: cacheRoot)
    }

    /// Asks `instance` for its demo wall. Unreachable or refusing, the demo last found there is used (its documents
    /// are on this iPhone once it was opened); without one the state says it failed. An instance without a demo
    /// forgets the old one and its files.
    func load(instance: URL) async {
        if self.instance != instance {
            self.instance = instance
            state = .loading
        } else if case .ready = state {
            // Refreshing an open demo: it stays on screen while the instance is asked.
        } else {
            state = .loading
        }
        let answer: Result<DemoWall?, any Error>
        do {
            answer = .success(try await DemoAPI(instance: instance, session: session).demoWall())
        } catch {
            answer = .failure(error)
        }
        guard self.instance == instance else {
            return
        }
        apply(answer, for: instance)
    }

    /// Drops the demo and everything it left on this iPhone (the reader now has a wall of their own).
    func forget() {
        if let instance {
            memory.remove(for: instance)
            clearFiles(of: instance)
        }
        state = .idle
    }

    private func apply(_ answer: Result<DemoWall?, any Error>, for instance: URL) {
        switch answer {
        case .success(let demo?):
            // Another wall is the demo now: the old one's files are of no use any more.
            if let old = memory.load(for: instance), old.wallId != demo.wallId {
                clearFiles(of: instance)
            }
            memory.save(demo, for: instance)
            state = .ready(demo)
        case .success(nil):
            memory.remove(for: instance)
            clearFiles(of: instance)
            state = .missing
        case .failure:
            if let saved = memory.load(for: instance) {
                state = .ready(saved)
            } else {
                state = .failed("The demo wall could not be loaded.")
            }
        }
    }

    private func clearFiles(of instance: URL) {
        WallCaches.clearDemo(for: instance, root: cacheRoot, memory: memoryCaches)
    }
}
