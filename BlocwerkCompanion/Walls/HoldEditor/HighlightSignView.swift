import SwiftUI

/// A look on its chip: the sign as on the photo, dark on a round spot of its colour. Without a sign the spot is a patch of
/// the colour, or a dashed ring where the hold is not painted either.
struct HighlightSignView: View {
    let look: HighlightLook

    var body: some View {
        mark.accessibilityHidden(true)
    }

    @ViewBuilder
    private var mark: some View {
        let color = Color(uiColor: look.color)
        let edge = Color(uiColor: HighlightLook.edge)
        if let sign = look.sign {
            sign.path
                .applying(CGAffineTransform(scaleX: 13 / 24, y: 13 / 24))
                .stroke(edge, style: StrokeStyle(lineWidth: 1.9, lineCap: .round, lineJoin: .round))
                .frame(width: 13, height: 13)
                .padding(3.5)
                .background(color, in: .circle)
        } else if look.painted {
            Circle().fill(color).frame(width: 20, height: 20)
        } else {
            // With the dark edge the ring is seen on the chosen chip too, which is white.
            ZStack {
                Circle().stroke(edge, lineWidth: 4)
                Circle().stroke(color, style: StrokeStyle(lineWidth: 2, dash: [3, 3]))
            }
            .frame(width: 16, height: 16)
            .padding(2)
        }
    }
}
