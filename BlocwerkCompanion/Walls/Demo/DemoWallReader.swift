import Foundation
import Observation

/// The instance's demo wall for a reader with no account: found with `DemoAPI`, read with `ShareTokenWallDataSource`.
/// The Walls tab shows it while `wallSource` is set and no account is signed in, or below an empty wall list. When the
/// demo is offered is decided by the caller (`WallsTabRules`): `load` while it is shown, `forget` once the reader
/// has a wall of their own.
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
    /// Debug UI tests: the demo and its reader, answered without the network (`DebugLaunch.demoStub`).
    @ObservationIgnored var stub: (demo: DemoWall, source: any WallDataSource)?

    /// The demo wall's reader; nil until one is found.
    var source: ShareTokenWallDataSource? {
        guard case .ready(let demo) = state, let instance else {
            return nil
        }
        return ShareTokenWallDataSource(instance: instance, demo: demo, session: session, root: cacheRoot)
    }

    /// What the wall screens read the demo through: the share-token source, or the stub's.
    var wallSource: (any WallDataSource)? {
        guard case .ready = state else {
            return nil
        }
        return stub?.source ?? source
    }

    /// The demo wall found, for its card and to know its routes.
    var demo: DemoWall? {
        if case .ready(let demo) = state {
            return demo
        }
        return nil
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
        if let stub {
            answer = .success(stub.demo)
        } else {
            do {
                answer = .success(try await DemoAPI(instance: instance, session: session).demoWall())
            } catch {
                answer = .failure(error)
            }
        }
        guard self.instance == instance else {
            return
        }
        apply(answer, for: instance)
    }

    /// Drops the demo and everything it left on this iPhone (the reader now has a wall of their own), also the files
    /// of one shown in an earlier run. Nothing to do when nothing was kept.
    func forget(on instance: URL? = nil) {
        if let target = instance ?? self.instance, state != .idle || memory.load(for: target) != nil {
            memory.remove(for: target)
            clearFiles(of: target)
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
