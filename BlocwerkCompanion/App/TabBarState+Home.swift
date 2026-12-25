import Foundation

extension TabBarState {
    /// The profile, and where the reader stands with its home wall: read together and applied in one go, so Home never
    /// opens before it was asked.
    static func readHome(
        from service: any ProfileService, access: AccessRequestAPI?
    ) async throws -> (profile: MeProfile, standing: WallStanding) {
        let profile = try await service.profile()
        let standing = await WallStanding.read(profile.homeWallId, access: access, service: service)
        return (profile, standing)
    }
}
