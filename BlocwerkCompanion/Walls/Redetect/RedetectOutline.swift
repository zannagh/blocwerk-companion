import SwiftUI

/// One outline on a picture of a re-detect card.
struct RedetectOutline: Equatable, Sendable {
    /// How it is drawn, in the web's colours.
    enum Role: Sendable {
        /// The hold the proposal is about.
        case focus
        /// The hold another one sits on.
        case base
        /// A hold that goes when the proposal is accepted.
        case going
        /// A hold that sits on the one the proposal is about.
        case onIt

        var color: Color {
            switch self {
            case .focus: .white
            case .base: Color(red: 1, green: 0.769, blue: 0)
            case .going: Color(red: 1, green: 0.42, blue: 0.42)
            case .onIt: Color(red: 0.31, green: 0.765, blue: 1)
            }
        }
    }

    let x: Double
    let y: Double
    let radius: Double
    let shape: [DocumentPoint]?
    let role: Role

    init(_ hold: PanelHold, _ role: Role) {
        (x, y, radius, shape) = (hold.x, hold.y, hold.radius, hold.shapePoints)
        self.role = role
    }

    init(_ seen: RedetectDetection, _ role: Role) {
        (x, y, radius, shape) = (seen.x, seen.y, seen.radius, seen.shapePoints)
        self.role = role
    }

    /// Its line on a photo shown at `size`.
    func path(in size: CGSize) -> Path {
        HoldOutline.path(x: x, y: y, radius: radius, shape: shape, in: size)
    }
}
