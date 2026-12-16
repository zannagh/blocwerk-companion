import Foundation

/// The one scan-first wall waiting for its scan, kept in the defaults like the other small things the app remembers.
/// Written when the wall is made and when the recorder opens; removed once the upload starts or the reader sets the
/// scan aside. A newer scan-first wall replaces it.
struct ScanFirstMemory {
    var defaults: UserDefaults = .standard

    static let key = "bwScanFirstWall"

    /// The waiting wall, if it was made on `instance`.
    func load(for instance: URL?) -> ScanFirstPending? {
        guard let instance,
              let data = defaults.data(forKey: Self.key),
              let pending = try? JSONDecoder().decode(ScanFirstPending.self, from: data),
              pending.instance == instance
        else {
            return nil
        }
        return pending
    }

    func save(_ pending: ScanFirstPending) {
        guard pending.instance != nil, let data = try? JSONEncoder().encode(pending) else {
            return
        }
        defaults.set(data, forKey: Self.key)
    }

    /// Forgets the waiting wall, only if it is this one (another may have replaced it meanwhile).
    func clear(_ wallId: UUID) {
        let stored = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(ScanFirstPending.self, from: $0) }
        if stored?.wallId == wallId {
            defaults.removeObject(forKey: Self.key)
        }
    }
}
