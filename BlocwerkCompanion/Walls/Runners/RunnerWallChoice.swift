import Foundation

/// One of the runner owner's walls, and whether the runner serves it.
struct RunnerWallChoice: Decodable, Equatable, Identifiable, Sendable {
    let wallId: UUID
    let name: String
    let serves: Bool

    var id: UUID {
        wallId
    }
}
