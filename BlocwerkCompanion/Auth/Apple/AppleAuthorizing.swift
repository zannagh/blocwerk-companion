import Foundation

/// Asks the system for an Apple identity token for a hashed nonce. The real one shows Apple's sheet; tests use a fake.
@MainActor
protocol AppleAuthorizing: AnyObject {
    /// The identity token (a JWT), or `AppleSignInError.cancelled` when the person closed the sheet.
    func identityToken(hashedNonce: String) async throws -> String
}
