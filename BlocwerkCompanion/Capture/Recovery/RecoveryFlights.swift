import Foundation

/// One recovery pass per folder at a time: the launch pass and the one from *Saved scans* must
/// not finalise a package together, or the later one, finding the journal gone, overwrites the
/// manifest with the few frames of the early one. A caller that arrives during a pass waits for
/// it and gets its result.
actor RecoveryFlights {
    static let shared = RecoveryFlights()

    private var running: [String: Task<[URL], Never>] = [:]

    func run(_ root: URL, pass: @escaping @Sendable () async -> [URL]) async -> [URL] {
        let key = root.standardizedFileURL.path(percentEncoded: false)
        if let current = running[key] {
            return await current.value
        }
        let task = Task { await pass() }
        running[key] = task
        let result = await task.value
        running[key] = nil
        return result
    }
}
