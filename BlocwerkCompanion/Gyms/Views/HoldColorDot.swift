import SwiftUI

/// The colour of a boulder's holds. Its name is said by what stands beside it.
struct HoldColorDot: View {
    let color: String?
    var size: CGFloat = 14

    var body: some View {
        Circle()
            .fill(fill)
            .overlay { Circle().strokeBorder(Color.gray.opacity(0.55)) }
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    private var fill: AnyShapeStyle {
        if color == SectionColor.several {
            let colors = ["red", "yellow", "green", "blue"].map { HoldPalette.rgb(HoldPalette.color($0).hex) }
            return AnyShapeStyle(AngularGradient(
                stops: colors.enumerated().flatMap { index, color in
                    [Gradient.Stop(color: color, location: Double(index) / 4), Gradient.Stop(color: color, location: Double(index + 1) / 4)]
                }, center: .center))
        }
        guard let color else {
            return AnyShapeStyle(Color.clear)
        }
        return AnyShapeStyle(HoldPalette.rgb(HoldPalette.color(color).hex))
    }
}
