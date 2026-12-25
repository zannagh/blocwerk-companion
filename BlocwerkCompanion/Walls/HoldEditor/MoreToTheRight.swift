import SwiftUI

/// On a row that scrolls sideways: while it goes on to the right, its end fades out under a small arrow. Without that a row
/// that happens to end between two controls looks complete.
struct MoreToTheRight: ViewModifier {
    @State private var goesOn = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { row in
                row.contentSize.width - row.contentOffset.x - row.containerSize.width > 8
            } action: { _, now in
                goesOn = now
            }
            .overlay(alignment: .trailing) {
                if goesOn {
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.bwBgSurface.opacity(0), .bwBgSurface], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 28)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.bwTextSecondary)
                            .frame(width: 20)
                            .frame(maxHeight: .infinity)
                            .background(.bwBgSurface)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
    }
}
