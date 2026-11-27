import SwiftUI

struct MockBadge: View {
    var body: some View {
        Label("Mock scan: synthetic wall", systemImage: "cube.transparent")
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.purple.opacity(0.85), in: .capsule)
            .foregroundStyle(.white)
    }
}
