import SwiftUI

/// The web's tile badge: Snapshot in green, Current photo in the accent, Earlier photo in dark blue.
struct GallerySourceBadge: View {
    let source: GallerySource

    var body: some View {
        Text(source.label)
            .font(.system(size: 10.4, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, BWSpace.s)
            .padding(.vertical, 2)
            .background(source.badgeColor, in: .rect(cornerRadius: 4))
    }
}
