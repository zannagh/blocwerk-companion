import Foundation

/// Where "It is here" says the hold is: a spot of its panel's photo, x and y 0…1.
struct LookOverSpotBody: Encodable, Equatable, Sendable {
    let panelId: UUID
    let x: Double
    let y: Double
}
