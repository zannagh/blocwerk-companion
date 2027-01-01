import Synchronization

/// One change of a finished package's manifest at a time: adding panel photos and mending a recovered package both read
/// it, change it and write it back.
enum ManifestLock {
    private static let busy = Mutex(())

    static func hold<Result>(_ change: () throws -> Result) rethrows -> Result {
        try busy.withLock { _ in try change() }
    }
}
