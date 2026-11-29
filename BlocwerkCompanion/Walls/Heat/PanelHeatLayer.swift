import SwiftUI

/// The heat over one panel photo, and with "Show counts" each hold's number of boulders at its centre.
struct PanelHeatLayer: View {
    let holds: [HoldsDocumentHold]
    let counts: [UUID: Int]
    let max: Int
    let aspect: CGFloat
    let showsCounts: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                if let image = heat {
                    Image(decorative: image, scale: 1).resizable().interpolation(.high)
                }
                if showsCounts {
                    ForEach(holds.filter { counts[$0.id] != nil }, id: \.id) { hold in
                        Text(verbatim: "\(counts[hold.id] ?? 0)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .background(.black.opacity(0.55), in: .capsule)
                            .position(x: hold.x * proxy.size.width, y: hold.y * proxy.size.height)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var heat: CGImage? {
        let points = holds.map { (x: $0.x, y: $0.y, radius: $0.radius, count: counts[$0.id] ?? 0) }
        return HeatField.image(holds: points, max: max, aspect: Double(aspect))
    }
}
