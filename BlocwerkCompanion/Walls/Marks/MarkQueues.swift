import Foundation

/// One mark queue per instance for the app's lifetime, so two screens (or two renders) never send the same writes
/// twice. Each queue reads its instance's file once.
@MainActor
enum MarkQueues {
    private static var queues: [String: MarkQueue] = [:]

    static func queue(
        for partition: String, reader: MarkReader = MarkReader(), makeWriter: () -> any MarkWriter
    ) -> MarkQueue {
        if let known = queues[partition] {
            return known
        }
        let made = MarkQueue(writer: makeWriter(), file: MarkQueueFile.url(partition: partition))
        queues[partition] = made
        made.partition = partition
        if partition == "fixtures" {
            made.discard()
            (DebugLaunch.queueSample + DebugLaunch.unclearSample).forEach(made.add)
            DebugLaunch.keepUnclearTraining(instance: partition)
        }
        // Before the first send: nothing of the stored queue may go for nobody in particular.
        made.signIn(reader)
        made.flush()
        return made
    }

    /// The queue of a source's instance; the fixtures' and a read-only reader's are never sent.
    static func queue(for source: any WallDataSource, reader: MarkReader) -> MarkQueue {
        queue(for: source.cacheIdentity, reader: reader) { writer(for: source) }
    }

    /// Tells a source's queue who is signed in, with a writer that signs with their key.
    static func signIn(_ reader: MarkReader, to source: any WallDataSource) {
        queue(for: source, reader: reader).signIn(reader, writer: writer(for: source))
    }

    /// Who sends a source's writes: its instance, never for the fixtures or a read-only reader (whose share-token
    /// client must not be asked to write).
    static func writer(for source: any WallDataSource) -> any MarkWriter {
        guard !source.isReadOnly, let http = source.instanceSource else {
            return UnsentMarkWriter()
        }
        return HTTPMarkWriter(client: http.client)
    }

    /// Sends what waits in every opened queue (the account agreed to the community rules).
    static func flushAll() {
        queues.values.forEach { $0.resumeAfterTerms() }
    }

    /// The queue of `partition` if it was opened (a read, for the connection pill).
    static func existing(for partition: String) -> MarkQueue? {
        queues[partition]
    }

    /// How many writes of `reader` wait for `instance`, loaded or only on disk: those a sign-out deletes.
    static func unsentCount(for instance: URL, reader: MarkReader) -> Int {
        waiting(for: instance).count { reader.owns($0) }
    }

    /// Every write waiting for `instance`, whoever made it.
    static func waiting(for instance: URL) -> [QueuedMark] {
        let partition = WallCaches.partition(for: instance)
        return queues[partition]?.entries ?? MarkQueueFile.load(from: MarkQueueFile.url(partition: partition)).entries
    }

    /// `reader` signed out: deletes their waiting writes, loaded or only on disk. All others stay.
    static func signOut(_ reader: MarkReader, of partition: String) {
        let url = MarkQueueFile.url(partition: partition)
        let stored: MarkQueueFile
        if let queue = queues[partition] {
            queue.signOut(reader)
            stored = MarkQueueFile(entries: queue.entries)
        } else {
            stored = MarkQueueFile(entries: MarkQueueFile.load(from: url).entries.filter { !reader.owns($0) })
        }
        if stored.entries.isEmpty {
            try? FileManager.default.removeItem(at: url)
        } else {
            stored.save(to: url)
        }
    }
}
