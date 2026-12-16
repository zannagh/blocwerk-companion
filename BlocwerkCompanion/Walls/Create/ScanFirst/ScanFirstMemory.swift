import Foundation

/// The scan-first walls waiting for their scans, kept in the defaults like the other small things the app remembers.
/// Each belongs to one instance and account. Written when the wall is made and when the recorder opens; removed once
/// the upload starts, when the reader sets the scan aside, when the wall is deleted or found stale, and on sign-out.
/// At most `limit` per account are kept, the most recently used first.
struct ScanFirstMemory {
    static let key = "bwScanFirstWalls"
    static let limit = 5
    /// The app's own, in the standard defaults. Tests pass a suite of their own.
    static var app: ScanFirstMemory { ScanFirstMemory(defaults: .standard) }

    let defaults: UserDefaults

    /// The walls waiting for `owner`, most recently used first.
    func load(for owner: ScanFirstOwner) -> [ScanFirstPending] {
        all().filter { $0.owner == owner }
    }

    /// The waiting entry of `wallId`, if it is `owner`'s.
    func pending(_ wallId: UUID, for owner: ScanFirstOwner) -> ScanFirstPending? {
        load(for: owner).first { $0.wallId == wallId }
    }

    /// Keeps `pending` first among its owner's walls; the oldest beyond `limit` is forgotten.
    func save(_ pending: ScanFirstPending) {
        var entries = all().filter { $0.wallId != pending.wallId }
        entries.insert(pending, at: 0)
        var mine = 0
        entries = entries.filter { entry in
            guard entry.owner == pending.owner else {
                return true
            }
            mine += 1
            return mine <= Self.limit
        }
        write(entries)
    }

    /// Forgets the wall, if it waits (only this one: another may have been made meanwhile).
    func clear(_ wallId: UUID) {
        remove { $0.wallId == wallId }
    }

    /// Sign-out: forgets the account's walls on `instance`, or every wall there when the account is not known.
    func forget(instance: URL, account: UUID?) {
        remove { $0.owner.instance == instance && (account == nil || $0.owner.account == account) }
    }

    private func remove(where matches: (ScanFirstPending) -> Bool) {
        let entries = all()
        let kept = entries.filter { !matches($0) }
        if kept.count != entries.count {
            write(kept)
        }
    }

    private func all() -> [ScanFirstPending] {
        defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([ScanFirstPending].self, from: $0) } ?? []
    }

    private func write(_ entries: [ScanFirstPending]) {
        if entries.isEmpty {
            defaults.removeObject(forKey: Self.key)
        } else if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
