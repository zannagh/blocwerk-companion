import Foundation

/// Where the personal API key for an instance is kept. One key per instance address.
protocol CredentialStore: Sendable {
    func key(for instance: URL) throws -> String?

    func save(_ key: String, for instance: URL) throws

    func delete(for instance: URL) throws

    /// Whether a key is stored, without reading it (no Face ID check).
    func hasKey(for instance: URL) -> Bool
}

extension CredentialStore {
    func hasKey(for instance: URL) -> Bool {
        ((try? key(for: instance)) ?? nil) != nil
    }

    /// Reads the key off the main actor and says when the read failed (the Keychain locked, Face ID not available yet),
    /// as distinct from no key being stored.
    func readKey(for instance: URL) async throws -> String? {
        try await Task.detached { try self.key(for: instance) }.value
    }

    /// Reads the key off the main actor: the Keychain can take a moment, and never blocks the screen.
    func loadKey(for instance: URL) async -> String? {
        await Task.detached { ((try? self.key(for: instance)) ?? nil) }.value
    }
}
