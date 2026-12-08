import Foundation

/// An outline as points on the hold's photo, with its holes.
struct HoldToolOutline: Decodable, Equatable, Sendable {
    let outer: [NormalizedPoint]
    let holes: [[NormalizedPoint]]
}
