import Foundation

/// Where the personal API key for an instance is kept. One key per instance address.
protocol CredentialStore: Sendable {
    func key(for instance: URL) throws -> String?

    func save(_ key: String, for instance: URL) throws

    func delete(for instance: URL) throws
}
