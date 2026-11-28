import Foundation
import Synchronization
@testable import Blocwerk

/// The Keychain's test double: same keying (the normalised instance address), kept in memory.
final class InMemoryCredentialStore: CredentialStore {
    private let items = Mutex<[String: String]>([:])

    var count: Int {
        items.withLock { $0.count }
    }

    func key(for instance: URL) throws -> String? {
        items.withLock { $0[KeychainCredentialStore.account(for: instance)] }
    }

    func save(_ key: String, for instance: URL) throws {
        items.withLock { $0[KeychainCredentialStore.account(for: instance)] = key }
    }

    func delete(for instance: URL) throws {
        _ = items.withLock { $0.removeValue(forKey: KeychainCredentialStore.account(for: instance)) }
    }
}
