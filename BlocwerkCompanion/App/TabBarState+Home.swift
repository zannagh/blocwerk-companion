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

    /// Asks where the reader stands with a wall a link opened, and marks it. The home wall has its own read (`refresh`).
    /// The answer, or `nil` when nothing was asked, or something changed meanwhile.
    @discardableResult
    func askAboutLink(
        to wallId: UUID, access: AccessRequestAPI?, service: any ProfileService
    ) async -> WallStanding? {
        guard let access, wallId != homeWallId else {
            return nil
        }
        let before = (resets, joins)
        let standing = await WallStanding.read(wallId, access: access, service: service)
        guard before == (resets, joins), wallId != homeWallId else {
            return nil
        }
        linkOpened(wallId, standing)
        return standing
    }
}
