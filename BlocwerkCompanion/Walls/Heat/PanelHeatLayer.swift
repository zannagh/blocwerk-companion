import SwiftUI

/// The heat over one panel photo, and with "Show counts" or close up each hold's number of boulders; or the usage
/// colours in place of both.
struct PanelHeatLayer: View {
    let holds: [HoldsDocumentHold]
    let counts: [UUID: Int]
    let max: Int
    let aspect: CGFloat
    @Binding var heat: PanelHeat
    let size: CGSize

    var body: some View {
        ZStack(alignment: .topLeading) {
            if heat.showsColours {
                PanelUsageLayer(holds: holds, counts: counts, size: size, drawsUnused: $heat.drawsUnused)
            } else {
                HeatCloud(points: points, max: max, aspect: aspect).equatable()
                HeatNumbersLayer(holds: holds, counts: counts, isOn: heat.showsCounts, size: size)
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var points: [HeatCloud.Point] {
        holds.map { HeatCloud.Point(x: $0.x, y: $0.y, radius: $0.radius, count: counts[$0.id] ?? 0) }
    }
}

/// The cloud alone. It is painted again only when a hold or a count is another one, not on every step of a zoom.
private struct HeatCloud: View, Equatable {
    struct Point: Equatable {
        let x: Double
        let y: Double
        let radius: Double
        let count: Int
    }

    let points: [Point]
    let max: Int
    let aspect: CGFloat

    var body: some View {
        if let image = HeatField.image(
            holds: points.map { (x: $0.x, y: $0.y, radius: $0.radius, count: $0.count) }, max: max, aspect: Double(aspect)) {
            Image(decorative: image, scale: 1).resizable().interpolation(.high)
        }
    }
}
