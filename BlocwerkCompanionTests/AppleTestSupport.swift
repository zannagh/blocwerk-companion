import Foundation
import LocalAuthentication
@testable import Blocwerk

/// Apple's sheet: answers with a token (or an error) and remembers the hashed nonce it was asked with.
@MainActor
final class FakeAppleAuthorizer: AppleAuthorizing {
    var answer: Result<String, AppleSignInError> = .success("apple.identity.token")
    private(set) var hashedNonces: [String] = []

    func identityToken(hashedNonce: String) async throws -> String {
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
    private(set) var allowedPasscode: [Bool] = []

    func availability() -> BiometricAvailability {
        available
    }

    func authenticate(reason: String, allowsPasscode: Bool) async -> BiometricResult {
        reasons.append(reason)
        allowedPasscode.append(allowsPasscode)
        return result
    }
}

/// A credential store that records how many keys were saved again (re-protected).
final class RecordingCredentialStore: CredentialStore, @unchecked Sendable {
    private let inner = InMemoryCredentialStore()
    var failOnSave = false
    private(set) var saves = 0

    func key(for instance: URL) throws -> String? { try inner.key(for: instance) }

    func save(_ key: String, for instance: URL) throws {
        if failOnSave {
            throw CredentialStoreError(status: errSecParam)
        }
        saves += 1
        try inner.save(key, for: instance)
    }

    func delete(for instance: URL) throws { try inner.delete(for: instance) }
}
