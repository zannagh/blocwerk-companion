import SwiftUI

struct MockBadge: View {
    let scene: String

    var body: some View {
        Label("Mock scan: \(scene)", systemImage: "cube.transparent")
            .bwFont(.chip)
            .padding(.vertical, BWSpace.s)
            .padding(.horizontal, BWSpace.xl)
            .foregroundStyle(BWNoticeKind.info.foreground)
            .background(Color.bwBgSurface.opacity(0.92), in: .capsule)
            .overlay { Capsule().strokeBorder(BWNoticeKind.info.foreground.opacity(0.4)) }
    }
}
