import Foundation

/// With `-bwTabSamples gyms` the sample walls stand in a gym, until they are taken out.
extension StubWallAdminService {
    func wallGym(_ wallId: UUID) async throws -> WallGym? {
        guard DebugLaunch.tabSamples?.contains("gyms") == true, !outOfGym.contains(wallId) else {
            return nil
        }
        return WallGym(gymId: UUID(), gymName: "Boulderhalle Nord", isOwner: true)
    }

    func takeOutOfGym(_ wallId: UUID) async throws {
        outOfGym.insert(wallId)
    }
}
