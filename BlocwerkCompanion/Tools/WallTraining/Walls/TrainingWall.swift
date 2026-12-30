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
    /// Nil from an instance before contract 1.18.
    var facts: TrainingWallFacts? = nil

    /// Nobody agrees here with less in front of them than on the website: without its words, agreeing happens there.
    var canAgreeHere: Bool {
        facts != nil
    }
}
