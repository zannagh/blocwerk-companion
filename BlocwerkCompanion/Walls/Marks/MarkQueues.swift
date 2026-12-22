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

    /// Writes from builds that stored neither account nor key belong to the key this iPhone still has from then
    /// (`keyTag`). With nil, that key is gone and another is about to be used: they wait for the reader's word.
    static func nameOldWrites(on instance: URL, keyTag: String?) {
        let partition = WallCaches.partition(for: instance)
        let tag = keyTag ?? QueuedMark.unknownTag
        if let queue = queues[partition] {
            queue.nameOldWrites(tag)
            return
        }
        let url = MarkQueueFile.url(partition: partition)
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
            return
        }
        var stored = MarkQueueFile.load(from: url)
        if stored.nameOldWrites(tag) {
            stored.save(to: url)
        }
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

    /// How many writes wait for `instance`, loaded or only on disk.
    static func unsentCount(for instance: URL) -> Int {
        let partition = WallCaches.partition(for: instance)
        return queues[partition]?.entries.count ?? MarkQueueFile.unsentCount(partition: partition)
    }

    /// Drops an instance's queue and its file, sent or not.
    static func discard(_ partition: String) {
        queues.removeValue(forKey: partition)?.discard()
        try? FileManager.default.removeItem(at: MarkQueueFile.url(partition: partition))
    }
}
