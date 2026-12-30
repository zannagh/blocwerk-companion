import Foundation

/// A wall's part of Wall Training. A refusal throws `APIError.rejected` with the instance's sentence; 404 for anybody
/// but the wall's owner, and from an instance without the routes.
protocol TrainingWallService: Sendable {
    func wall(_ wallId: UUID) async throws -> TrainingWall
    func switchOn(_ wallId: UUID, textVersion: Int) async throws -> TrainingWall
    /// Switches off and takes back every training photo made from the wall.
    func switchOff(_ wallId: UUID) async throws
    func offer(_ wallId: UUID) async throws -> TrainingWallOffer
    func makePhotos(_ wallId: UUID, generation: Int) async throws -> TrainingWallMade
    /// Wall Training's own notice, which comes before the wall's text.
    func readNotice(version: Int) async throws
}
