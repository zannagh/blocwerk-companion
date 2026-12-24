import Foundation

extension WallPaths {
    /// A wall boulder's path for a device key, under which its grade votes are.
    static func boulder(_ wallId: UUID, _ boulderId: UUID) -> String {
        "/api/v1/walls/\(id(wallId))/boulders/\(id(boulderId))"
    }
}
