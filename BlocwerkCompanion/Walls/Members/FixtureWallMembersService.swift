import Foundation

/// Sample members and links for screenshots (`-bwProfileFixtures YES`).
struct FixtureWallMembersService: WallMembersService {
    static let memberId = UUID(uuidString: "6B1B0C2E-1111-4A6F-9C11-0000000000AA")!

    var cacheIdentity: String { "fixture" }

    func members(of wallId: UUID) async throws -> [WallMember] {
        let since = Date(timeIntervalSince1970: 1_717_200_000)
        return [
            WallMember(userId: UUID(), name: "Alex Climber", avatarUrl: nil, role: "Admin", isOwner: true, joinedAt: since),
            WallMember(userId: Self.memberId, name: "Sam Sender", avatarUrl: nil, role: "Moderator", isOwner: false, joinedAt: since),
            WallMember(userId: UUID(), name: "Jo Crimper", avatarUrl: nil, role: "Member", isOwner: false, joinedAt: since),
            WallMember(userId: UUID(), name: "Robin Dyno", avatarUrl: nil, role: "Member", isOwner: false, joinedAt: since),
        ]
    }

    func inviteLink(for wallId: UUID) async throws -> WallShareLink {
        WallShareLink(token: "sampleinvitetoken", url: URL(string: "https://blocwerk.app/join/sampleinvitetoken")!, expiresAt: nil)
    }

    func visitLink(for wallId: UUID) async throws -> WallShareLink {
        WallShareLink(token: "samplevisittoken", url: URL(string: "https://blocwerk.app/visit/samplevisittoken")!, expiresAt: .now.addingTimeInterval(3_600))
    }

    func preview(token: String) async throws -> JoinPreview? {
        JoinPreview(wallId: FixtureProfileService.wallId, name: "Home Wall", memberCount: 4)
    }

    func join(token: String) async throws -> JoinedWall {
        JoinedWall(wallId: FixtureProfileService.wallId, name: "Home Wall")
    }
}
