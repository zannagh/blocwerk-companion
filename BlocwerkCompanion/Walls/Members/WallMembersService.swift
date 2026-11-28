import Foundation

/// The wall page's members, links and joining on one instance (`APIWallMembersService`) or as samples
/// (`FixtureWallMembersService`).
protocol WallMembersService: Sendable {
    var cacheIdentity: String { get }

    func members(of wallId: UUID) async throws -> [WallMember]
    /// A new or the same invite link, to share.
    func inviteLink(for wallId: UUID) async throws -> WallShareLink
    /// A one-time read-only visitor link, to share.
    func visitLink(for wallId: UUID) async throws -> WallShareLink
    func join(token: String) async throws -> JoinedWall
    /// What the invite is for, without joining; nil when the instance cannot tell (an older server).
    func preview(token: String) async throws -> JoinPreview?
}
