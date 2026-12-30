import Foundation

/// `GET /api/v1/walls/{id}/training`: the wall's switch "Offer this wall's photos for training", for its owner.
struct TrainingWall: Codable, Hashable, Sendable {
    let on: Bool
    let since: Date?
    /// On, but with an older text: photos are made again once the owner agreed to this one.
    let textChanged: Bool
    /// The owner may use Wall Training. Switching off is always possible.
    let canSwitchOn: Bool
    /// The training photos made from this wall, which switching off takes back.
    let photos: Int
    let text: TrainingWallText
    /// What has to be read before agreeing; nil once read.
    var notice: TrainingNotice? = nil
}
