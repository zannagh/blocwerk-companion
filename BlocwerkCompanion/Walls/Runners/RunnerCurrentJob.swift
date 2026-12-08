import Foundation

/// The job a runner holds now; `otherWall` when it belongs to a wall the reader does not administer.
struct RunnerCurrentJob: Decodable, Equatable, Sendable {
    let wallName: String?
    let progress: Double
    let stage: String?
    var otherWall = false
}
