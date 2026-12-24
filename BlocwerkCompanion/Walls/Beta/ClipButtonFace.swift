import SwiftUI

/// The small round button on a clip's corner: "×" and "…" look alike, and either takes a tap within 44 points.
struct ClipButtonFace: View {
    let systemName: String
    /// The corner of the clip it sits in.
    let corner: Alignment

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 24, height: 24)
            .background(.black.opacity(0.55), in: .circle)
            .padding(BWSpace.s)
            .frame(width: 44, height: 44, alignment: corner)
            .contentShape(.rect)
    }
}
