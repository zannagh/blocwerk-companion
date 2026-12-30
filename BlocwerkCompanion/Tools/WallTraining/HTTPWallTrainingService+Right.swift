import Foundation

/// "Right" on a training photo's labels (`…/projects/{id}/holds/{holdId}/right`).
extension HTTPWallTrainingService {
    /// The contract version that added it.
    static let rightSince = ContractVersion(major: 1, minor: 7)

    func canSayRight() async -> Bool {
        await serves(Self.rightSince)
    }

    func sayRight(_ id: UUID, hold: UUID, stamp: Int, right: Bool) async throws -> TrainingRightSaved {
        try await decode(
            Self.projectPath(id, "/holds/\(WallPaths.id(hold))/right"), method: "PUT",
            body: try JSONEncoder().encode(TrainingRightRequest(stamp: stamp, right: right)))
    }
}
