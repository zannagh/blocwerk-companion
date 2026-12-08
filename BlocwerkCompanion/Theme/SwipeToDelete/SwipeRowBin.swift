import SwiftUI

/// The red bin behind a swipe-to-delete row; its glyph follows Dynamic Type, its width comes from the row.
struct SwipeRowBin: View {
    let width: CGFloat
    let isShown: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            Image(systemName: "trash")
                .font(.body.weight(.semibold))
                .imageScale(.large)
                .foregroundStyle(.white)
                .frame(width: width)
                .frame(maxHeight: .infinity)
                .background(Color.red, in: .rect(cornerRadius: BWRadius.small))
        }
        .buttonStyle(.plain)
        .opacity(isShown ? 1 : 0)
        .allowsHitTesting(isShown)
        // The row offers the delete as its own action.
        .accessibilityHidden(true)
    }
}
