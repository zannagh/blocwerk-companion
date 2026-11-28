import Foundation

/// Where the Profile reads and writes: the instance's `/api/v1/me/profile` (`APIProfileService`) or a sample
/// (`FixtureProfileService`).
protocol ProfileService: Sendable {
    var cacheIdentity: String { get }

    func profile() async throws -> MeProfile
    /// Merges `patch` and returns the whole profile.
    func update(_ patch: ProfilePatch) async throws -> MeProfile
    /// The walls the home wall can be picked from.
    func walls() async throws -> [MeWall]
    /// A wall mate's profile with their progression over `windowDays`, grouped by `groupBy` (`Day`, `Week`, `Month`);
    /// nil when they are not a member the reader shares a wall with.
    func member(_ id: UUID, windowDays: Int, groupBy: String) async throws -> UserProfile?
    /// A one-time nonce for an Apple link request (the same anonymous route sign-in uses).
    func appleNonce() async throws -> String
    /// Links the signed-in account to the Apple ID that signed `identityToken`.
    func linkApple(identityToken: String, nonce: String) async throws
    func unlinkApple() async throws
    /// The sign-in set-up (email, password, two-factor, linked logins), read-only.
    func security() async throws -> AccountSecurity
    /// Replaces the picture (`image/jpeg`, `image/png` or `image/webp`, at most 30 MB); returns the profile.
    func setAvatar(_ image: Data, contentType: String) async throws -> MeProfile
    /// Removes the picture; returns the profile without one.
    func removeAvatar() async throws -> MeProfile
}

extension ProfileService {
    func appleNonce() async throws -> String {
        throw APIError.status(404)
    }

    func linkApple(identityToken: String, nonce: String) async throws {
        throw APIError.status(404)
    }

    func unlinkApple() async throws {
        throw APIError.status(404)
    }

    func security() async throws -> AccountSecurity {
        throw APIError.status(404)
    }

    func setAvatar(_ image: Data, contentType: String) async throws -> MeProfile {
        throw APIError.status(404)
    }

    func removeAvatar() async throws -> MeProfile {
        throw APIError.status(404)
    }
}
