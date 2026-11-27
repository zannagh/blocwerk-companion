import SwiftUI

struct MockBadge: View {
    var body: some View {
        Label("Mock scan: synthetic wall", systemImage: "cube.transparent")
            .bwFont(.chip)
            .padding(.vertical, BWSpace.s)
            .padding(.horizontal, BWSpace.xl)
            .foregroundStyle(BWNoticeKind.info.foreground)
            .background(Color.bwBgSurface.opacity(0.92), in: .capsule)
            .overlay { Capsule().strokeBorder(BWNoticeKind.info.foreground.opacity(0.4)) }
    }
}
