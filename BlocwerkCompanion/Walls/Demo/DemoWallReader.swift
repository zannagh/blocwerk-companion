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
    /// Failed asks in a row with no demo to fall back on: how long the next automatic one waits (`DemoRetry`).
    private(set) var failures = 0

    @ObservationIgnored var memory = DemoWallMemory()
    @ObservationIgnored var session: URLSession?
    /// Where the demo's files go: the app's caches, or (tests) a folder of their own.
    @ObservationIgnored var cacheRoot: URL?
    @ObservationIgnored var memoryCaches = WallMemoryCaches.shared
    /// Debug UI tests: the demo and its reader, answered without the network (`DebugLaunch.demoStub`).
    @ObservationIgnored var stub: (demo: DemoWall, source: any WallDataSource)?
    /// Raised by every ask and by `forget`: an answer for an older one is dropped.
    @ObservationIgnored private var generation = 0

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
    /// forgets the old one and its files. Only the latest ask counts: one overtaken by another or by `forget` changes
    /// nothing. `showsLoading` false keeps a failed screen up while it is asked again (the automatic retry).
    func load(instance: URL, showsLoading: Bool = true) async {
        if self.instance != instance {
            self.instance = instance
            failures = 0
            state = .loading
        } else if case .ready = state {
            // Refreshing an open demo: it stays on screen while the instance is asked.
        } else if showsLoading || !isFailed {
            state = .loading
        }
        generation += 1
        let asked = generation
        let answer = await ask(instance)
        guard generation == asked, self.instance == instance else {
            return
        }
        apply(answer, for: instance)
    }

    /// Asks again, without the Loading screen, only while the demo could not be loaded (the automatic retry).
    func retry() async {
        guard isFailed, let instance else {
            return
        }
        await load(instance: instance, showsLoading: false)
    }

    /// Drops the demo and everything it left on this iPhone (the reader now has a wall of their own), also the files
    /// of one shown in an earlier run. Nothing to do when nothing was kept.
    func forget(on instance: URL? = nil) {
        if let target = instance ?? self.instance, state != .idle || memory.load(for: target) != nil {
            memory.remove(for: target)
            clearFiles(of: target)
        }
        generation += 1
        failures = 0
        state = .idle
    }

    private var isFailed: Bool {
        if case .failed = state {
            return true
        }
        return false
    }

    private func ask(_ instance: URL) async -> Result<DemoWall?, any Error> {
        if let stub {
            return .success(stub.demo)
        }
        do {
            return .success(try await DemoAPI(instance: instance, session: session).demoWall())
        } catch {
            return .failure(error)
        }
    }

    private func apply(_ answer: Result<DemoWall?, any Error>, for instance: URL) {
        switch answer {
        case .success(let demo?):
            // Another wall is the demo now: the old one's files are of no use any more.
            if let old = memory.load(for: instance), old.wallId != demo.wallId {
                clearFiles(of: instance)
            }
            memory.save(demo, for: instance)
            failures = 0
            state = .ready(demo)
        case .success(nil):
            memory.remove(for: instance)
            clearFiles(of: instance)
            failures = 0
            state = .missing
        case .failure(let error):
            if let saved = memory.load(for: instance) {
                failures = 0
                state = .ready(saved)
            } else {
                failures += 1
                state = .failed(Self.failureMessage(error, instance: instance))
            }
        }
    }

    /// Why it failed, for the line under the failed screen's title (which already says the demo did not load).
    static func failureMessage(_ error: any Error, instance: URL) -> String {
        let host = instance.host() ?? "The instance"
        return error is URLError ? "\(host) could not be reached." : "\(host) did not give out its demo wall just now."
    }

    private func clearFiles(of instance: URL) {
        WallCaches.clearDemo(for: instance, root: cacheRoot, memory: memoryCaches)
    }
}
