import Foundation

/// Asks the system for Apple's answer to a hashed nonce. The real one shows Apple's sheet; tests use a fake.
@MainActor
protocol AppleAuthorizing: AnyObject {
    /// What Apple signed, or `AppleSignInError.cancelled` when the person closed the sheet.
    func authorize(hashedNonce: String) async throws -> AppleAuthorization
}
