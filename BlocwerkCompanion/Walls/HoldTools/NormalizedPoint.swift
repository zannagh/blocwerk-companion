import Foundation

/// A point on a hold's photo, 0..1.
struct NormalizedPoint: Codable, Equatable, Sendable {
    let x: Double
    let y: Double
}
