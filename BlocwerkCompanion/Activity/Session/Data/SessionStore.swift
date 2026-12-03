import Foundation

/// The live session as last read from one instance, kept so that it shows again after a restart without a connection.
struct SessionStore {
    let key: String
    /// The signed-in account; nil until the instance has said who it is.
    let accountId: UUID?
    private let defaults: UserDefaults

    /// Without a time to close, a stored session older than this is not believed any more.
    static let longest: TimeInterval = 16 * 3_600

    init(partition: String, accountId: UUID? = nil, defaults: UserDefaults = .standard) {
        key = Self.key(for: partition)
        self.accountId = accountId
        self.defaults = defaults
    }

    static func key(for partition: String) -> String {
        "liveSession-\(partition)"
    }

    func load(now: Date = .now) -> ClimbingSession? {
        guard let stored, belongsHere(stored) else {
            return nil
        }
        let session = stored.session
        guard session.endedAt == nil,
              (session.closesAt ?? session.startedAt.addingTimeInterval(Self.longest)) > now
        else {
            return nil
        }
        return session
    }

    func save(_ session: ClimbingSession?) {
        guard let session else {
            defaults.removeObject(forKey: key)
            return
        }
        // The account is not known until the instance answers: the same session keeps the one it had.
        let known = stored.flatMap { $0.session.id == session.id ? $0.accountId : nil }
        if let data = try? JSONEncoder().encode(StoredSession(session: session, accountId: accountId ?? known)) {
            defaults.set(data, forKey: key)
        }
    }

    private var stored: StoredSession? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(StoredSession.self, from: $0) }
    }

    /// Another account's session is ignored; with either account unknown it counts as the reader's own.
    private func belongsHere(_ stored: StoredSession) -> Bool {
        guard let accountId, let owner = stored.accountId else {
            return true
        }
        return accountId == owner
    }
}
