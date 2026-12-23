import Foundation
import LocalAuthentication
@testable import Blocwerk

/// Apple's sheet: answers with a token and a code (or an error) and remembers the hashed nonce it was asked with.
@MainActor
final class FakeAppleAuthorizer: AppleAuthorizing {
    var answer: Result<AppleAuthorization, AppleSignInError> = .success(
        AppleAuthorization(identityToken: "apple.identity.token", authorizationCode: "apple-code"))
    private(set) var hashedNonces: [String] = []

    func authorize(hashedNonce: String) async throws -> AppleAuthorization {
        hashedNonces.append(hashedNonce)
        return try answer.get()
    }
}

/// Face ID: passes or refuses on demand and counts its questions.
@MainActor
final class FakeBiometricAuthenticator: BiometricAuthenticating {
    var available = BiometricAvailability.available
    var result = BiometricResult.success(nil)
    private(set) var reasons: [String] = []

    func availability() -> BiometricAvailability {
        available
    }

    func authenticate(reason: String) async -> BiometricResult {
        reasons.append(reason)
        return result
    }
}

/// A credential store that records how many keys were saved again (re-protected).
final class RecordingCredentialStore: CredentialStore, @unchecked Sendable {
    private let inner = InMemoryCredentialStore()
    var failOnSave = false
    /// Saving this instance's key fails (the others work).
    var failFor: URL?
    private(set) var saves = 0

    func key(for instance: URL) throws -> String? { try inner.key(for: instance) }

    func save(_ key: String, for instance: URL) throws {
        if failOnSave || instance == failFor {
            throw CredentialStoreError(status: errSecParam)
        }
        saves += 1
        try inner.save(key, for: instance)
    }

    func delete(for instance: URL) throws { try inner.delete(for: instance) }
}
