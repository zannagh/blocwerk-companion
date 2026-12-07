import SwiftUI

/// The web's browser card shapes: All across the grid (hero), the portrait pair By Hold Type and By Style (tall),
/// the reader's own lists (mine) and a card page's cards (tile). Landing cards are tinted by their own colour.
enum BoulderBrowseCardShape {
    case hero
    case tall(tone: Color)
    case mine(tone: Color)
    case tile

    var tone: Color {
        switch self {
        case .tall(let tone), .mine(let tone): tone
        case .hero, .tile: .bwAccent
        }
    }

    var iconSize: CGFloat {
        switch self {
        case .hero, .tall: 56
        case .mine, .tile: 40
        }
    }

    var isLanding: Bool {
        if case .tile = self {
            return false
        }
        return true
    }
}
