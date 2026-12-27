import CoreGraphics
import Foundation

/// A section as it is drawn on a floor.
struct GymMapPatch: Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let points: [CGPoint]
    let age: GymMapAge
    /// The filter leaves nothing of it.
    var isPale = false
    /// What stands in the pill under its name; nil when the section shows no boulders.
    var count: String?
}
