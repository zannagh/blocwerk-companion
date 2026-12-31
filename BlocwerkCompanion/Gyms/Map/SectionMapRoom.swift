import SwiftUI

/// The place of a section's map on its page, the same before and after the map is read.
struct SectionMapRoom: ViewModifier {
    /// The width of the page it scrolls in, as last measured.
    @Binding var page: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(height: SectionSpot.room(page: page))
            .clipShape(.rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.bwBorder, lineWidth: 1))
            .onGeometryChange(for: CGFloat.self) { $0.bounds(of: .scrollView)?.width ?? 0 } action: { page = $0 }
    }
}
