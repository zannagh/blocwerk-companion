import Foundation

extension WallPaths {
    /// Which grades of the wall's boulders are disputed (members, device key).
    static func gradeDisputes(_ wallId: UUID) -> String {
        "/api/v1/walls/\(id(wallId))/grade-disputes"
    }
}
