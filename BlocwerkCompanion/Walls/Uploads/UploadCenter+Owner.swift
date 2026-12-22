import Foundation

/// Whose the uploads are: a clip or photo goes only with the key of the person who chose it, and nobody else sees it.
extension UploadCenter {
    /// `reader` is signed in to `instance`: their uploads for it carry both the account and the key in use from now on.
    /// The account outlives this key, and the key is known without a signal. Other instances' uploads keep theirs.
    func signIn(_ reader: MarkReader, instance: String) {
        guard reader.accountId != nil else {
            return
        }
        var changed = false
        for index in jobs.indices where jobs[index].instance == instance && reader.owns(jobs[index]) {
            if jobs[index].ownerId != reader.accountId || jobs[index].ownerTag != reader.keyTag {
                jobs[index].setOwner(reader)
                changed = true
            }
        }
        if changed {
            persist()
        }
    }

    /// `reader` signed out of an instance: their uploads stop and go, with their files. All others stay.
    func signOut(_ reader: MarkReader, of instance: String) {
        if let tag = reader.keyTag {
            signedOutTags.insert(tag)
        }
        for job in jobs where job.instance == instance && reader.owns(job) {
            remove(job)
        }
        persist()
    }

    /// The uploads of `reader` that a sign-out would lose: under way, or stopped and still to be sent.
    func unsentCount(on instance: String, reader: MarkReader) -> Int {
        jobs.count { $0.instance == instance && $0.isUnsent && reader.owns($0) }
    }

    /// Whether anybody's upload waits for an instance.
    func hasUnsent(on instance: String) -> Bool {
        jobs.contains { $0.instance == instance && $0.isUnsent }
    }

    /// Uploads the app cannot tell the owner of: from an older version, or from a sign-in the instance never named. One
    /// still under way goes on with the key it was started with.
    func unclear(on instance: String, reader: MarkReader) -> [UploadJob] {
        jobs.filter { isUnclear($0, on: instance, reader: reader) }
    }

    /// "Send as mine": they are sent now, with the reader's key.
    func claimUnclear(on instance: String, reader: MarkReader, client: APIClient) async {
        let claimed = unclear(on: instance, reader: reader).map(\.id)
        for index in jobs.indices where claimed.contains(jobs[index].id) {
            jobs[index].setOwner(reader)
        }
        persist()
        for id in claimed {
            await retry(id, client: client, reader: reader)
        }
    }

    func deleteUnclear(on instance: String, reader: MarkReader) {
        unclear(on: instance, reader: reader).forEach(remove)
        persist()
    }

    private func isUnclear(_ job: UploadJob, on instance: String, reader: MarkReader) -> Bool {
        job.instance == instance && !job.isActive && job.state != .done && reader.isKnown && reader.ownership(of: job) == .unclear
    }

    private func remove(_ job: UploadJob) {
        if job.isActive {
            cancelTransfer(job.id)
        }
        UploadFiles.remove(job.bodyFile)
        jobs.removeAll { $0.id == job.id }
    }
}
