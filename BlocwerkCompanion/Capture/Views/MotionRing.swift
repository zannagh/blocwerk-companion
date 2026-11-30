import SwiftUI

/// An amber frame around the screen while the camera moves too fast, with a small "Slower"
/// at its top. Calmer than a banner: it is in the corner of the eye, not over the wall.
struct MotionRing: View {
    let isShowing: Bool

    static let amber = Color(red: 1, green: 0.7, blue: 0.1)

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 44)
                .strokeBorder(Self.amber, lineWidth: 6)
            Label("Slower", systemImage: "tortoise.fill")
                .bwFont(.chip)
                .padding(.vertical, BWSpace.xs)
                .padding(.horizontal, BWSpace.l)
                .foregroundStyle(.black)
                .background(Self.amber, in: .capsule)
                .offset(y: -2)
        }
        .padding(2)
        .ignoresSafeArea()
        .opacity(isShowing ? 1 : 0)
        .animation(.easeInOut(duration: 0.3), value: isShowing)
        .allowsHitTesting(false)
        .accessibilityHidden(!isShowing)
    }
}
