import SwiftUI

/// One small line where the wall shows its own version of a product. The documents do not say so, so it is asked
/// when the line comes on screen; without an answer there is none.
struct HoldProductOwnVersionLine: View {
    let productId: UUID
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @State private var isOwn = false

    var body: some View {
        Group {
            if isOwn {
                Text(HoldProductText.ownVersion).bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else {
                Color.clear.frame(height: 0).accessibilityHidden(true)
            }
        }
        .task(id: productId) {
            isOwn = await source?.showsOwnVersion(of: productId, wallId: wallId) ?? false
        }
    }
}
