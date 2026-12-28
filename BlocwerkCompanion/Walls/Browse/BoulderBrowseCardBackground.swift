import SwiftUI

/// A browser card's fill, as the web's: All is an accent gradient with a light sheen, the other landing cards fade
/// from their tint into the surface, a card page's cards are plain surface.
struct BoulderBrowseCardBackground: View {
    let shape: BoulderBrowseCardShape

    var body: some View {
        switch shape {
        case .hero:
            ZStack {
                LinearGradient(
                    colors: [.bwAccentFill, Color.bwAccentFill.mix(with: .bwTopBarBg, by: 0.45)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(
                    colors: [.white.opacity(0.22), .clear], center: UnitPoint(x: 0.85, y: 0), startRadius: 0, endRadius: 220)
            }
        case .tall, .mine:
            LinearGradient(
                stops: [
                    .init(color: shape.tone.mix(with: .bwBgSurface, by: 0.87), location: 0),
                    .init(color: .bwBgSurface, location: 0.72),
                ],
                startPoint: UnitPoint(x: 0.33, y: 0), endPoint: UnitPoint(x: 0.67, y: 1))
        case .tile:
            Color.bwBgSurface
        }
    }
}
