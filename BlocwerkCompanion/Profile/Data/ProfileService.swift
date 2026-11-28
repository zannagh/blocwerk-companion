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
}
