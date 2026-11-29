import Foundation

/// `GET /alive`, which answers anyone, signed in or not, also while the instance is busy with an update.
struct AliveBeacon: Decodable, Equatable {
    var instanceId: String?
    var announcement: Bool
    var message: String?
    var expiresAt: Date?

    /// The announcement, while it still holds; nil when there is none or it has run out.
    func maintenance(now: Date = .now) -> SyncMaintenance? {
        guard announcement else {
            return nil
        }
        if let expiresAt, expiresAt <= now {
            return nil
        }
        return SyncMaintenance(message: message.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 })
    }
}

/// Asks the active instance whether it announced an update.
enum AliveWatcher {
    static func read(instance: URL?) async -> SyncMaintenance? {
        guard let instance else {
            return nil
        }
        let client = APIClient(baseURL: instance)
        let beacon = try? await client.getDocument("/alive", as: AliveBeacon.self)
        return beacon?.maintenance()
    }
}
