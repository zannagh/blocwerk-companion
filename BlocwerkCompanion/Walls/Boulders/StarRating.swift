import SwiftUI

/// Read-only stars filled to the average, as the web app's star rating.
struct StarRating: View {
    let value: Double
    var size: CGFloat = 16

    var body: some View {
        let stars = Text(String(repeating: "★", count: 5)).font(.system(size: size))
        stars
            .foregroundStyle(.bwStarOff)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    stars
                        .foregroundStyle(.bwStarGold)
                        .frame(width: proxy.size.width * min(max(value, 0), 5) / 5, alignment: .leading)
                        .clipped()
                }
            }
            .fixedSize()
            .accessibilityLabel(String(format: "%.1f of 5 stars", value))
    }
}
