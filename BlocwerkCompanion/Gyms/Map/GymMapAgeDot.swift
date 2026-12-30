import SwiftUI

/// The dot that says how new a section is, in the legend and on the cards.
struct GymMapAgeDot: View {
    let age: GymMapAge

    var body: some View {
        Circle()
            .fill(Self.color(age))
            .strokeBorder(.bwMapLine, lineWidth: 1.4)
            .frame(width: 14, height: 14)
            .accessibilityHidden(true)
    }

    static func color(_ age: GymMapAge) -> Color {
        switch age {
        case .fresh: .bwMapFresh
        case .month: .bwMapMonth
        case .older, .undated: .bwMapOlder
        }
    }
}
