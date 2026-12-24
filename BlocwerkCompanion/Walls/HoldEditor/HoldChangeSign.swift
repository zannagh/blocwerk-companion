import SwiftUI

/// A kind's sign as on the photo: dark on a round spot of its colour.
struct HoldChangeSign: View {
    let look: HoldChangeLook

    var body: some View {
        look.sign
            .applying(CGAffineTransform(scaleX: 13 / 24, y: 13 / 24))
            .stroke(Color(uiColor: HoldChangeLook.edge), style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
            .frame(width: 13, height: 13)
            .padding(3.5)
            .background(Color(uiColor: look.color), in: .circle)
            .accessibilityHidden(true)
    }
}
