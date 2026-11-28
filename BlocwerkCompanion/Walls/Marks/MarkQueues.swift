import Foundation

/// One mark queue per instance for the app's lifetime, so two screens (or two renders) never send the same writes
/// twice. Each queue reads its instance's file once.
@MainActor
enum MarkQueues {
    private static var queues: [String: MarkQueue] = [:]

    static func queue(for partition: String, makeWriter: () -> any MarkWriter) -> MarkQueue {
        if let known = queues[partition] {
            return known
        }
        let made = MarkQueue(writer: makeWriter(), file: MarkQueueFile.url(partition: partition))
        queues[partition] = made
        if partition == "fixtures" {
            made.discard()
            DebugLaunch.queueSample.forEach(made.add)
        }
        made.flush()
        return made
    }

    /// Drops an instance's queue and its file, sent or not.
    static func discard(_ partition: String) {
        queues.removeValue(forKey: partition)?.discard()
        try? FileManager.default.removeItem(at: MarkQueueFile.url(partition: partition))
    }
}
