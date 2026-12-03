import Foundation

/// The live session as last read from one instance, kept so that it shows again after a restart without a connection.
struct SessionStore {
    let key: String
    private let defaults: UserDefaults

    /// Without a time to close, a stored session older than this is not believed any more.
    static let longest: TimeInterval = 16 * 3_600

    init(partition: String, defaults: UserDefaults = .standard) {
        key = Self.key(for: partition)
        self.defaults = defaults
    }

    static func key(for partition: String) -> String {
        "liveSession-\(partition)"
    }

    func load(now: Date = .now) -> ClimbingSession? {
        guard let data = defaults.data(forKey: key),
              let session = try? JSONDecoder().decode(ClimbingSession.self, from: data),
              session.endedAt == nil,
              (session.closesAt ?? session.startedAt.addingTimeInterval(Self.longest)) > now
        else {
            return nil
        }
        return session
    }

    func save(_ session: ClimbingSession?) {
        guard let session, let data = try? JSONEncoder().encode(session) else {
            defaults.removeObject(forKey: key)
            return
        }
        defaults.set(data, forKey: key)
    }
}
