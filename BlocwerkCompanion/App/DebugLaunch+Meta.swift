import Foundation

/// Debug launch arguments for `boulder-meta` over the fixtures.
extension DebugLaunch {
    /// `-bwMetaSample YES`: the stub answers `boulder-meta` (see `StubSetterReadService.meta`).
    static var metaSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwMetaSample")
        #else
        false
        #endif
    }

    /// `-bwMovedHolds <n>`: with `-bwMetaSample YES`, this many holds of the first boulder moved; nil: the instance did not say.
    static var movedHolds: Int? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "bwMovedHolds").flatMap { Int($0) }
        #else
        nil
        #endif
    }

    /// `-bwThenSample YES`: the stub answers a boulder's older state (see `StubGenerationReadService`).
    static var thenSample: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "bwThenSample")
        #else
        false
        #endif
    }

    /// The sample's creator id; nobody signs in on the fixtures, so "Created by me" finds none.
    static let metaSampleReader = UUID(uuidString: "00000000-0000-4000-8000-00000000b0b0")!
}
