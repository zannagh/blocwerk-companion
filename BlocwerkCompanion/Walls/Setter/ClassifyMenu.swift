import SwiftUI

/// The web's radial classify menu, at the tapped hold: Top above, Start below, Middle right, Foot left, × in the
/// middle cancels; a hold already in the boulder gets a bin below to remove it.
struct ClassifyMenu: View {
    let current: HoldQuadrant?
    let choose: (HoldQuadrant) -> Void
    let remove: () -> Void
    let cancel: () -> Void

    private static let radius: CGFloat = 58

    var body: some View {
        ZStack {
            Circle()
                .fill(.bwBgSurface.opacity(0.78))
                .overlay { Circle().strokeBorder(current == nil ? Color.bwBorder : .bwAccent, lineWidth: current == nil ? 1 : 2) }
                .frame(width: Self.radius * 2 + 64, height: Self.radius * 2 + 64)
                .bwShadow(.lg)
            choice(.top, x: 0, y: -Self.radius)
            choice(.start, x: 0, y: Self.radius)
            choice(.middle, x: Self.radius, y: 0)
            choice(.foot, x: -Self.radius, y: 0)
            Button("Cancel", systemImage: "xmark", action: cancel)
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.bwTextSecondary)
                .frame(width: 44, height: 44)
            if current != nil {
                Button("Remove from boulder", systemImage: "trash", action: remove)
                    .labelStyle(.iconOnly)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.bwDangerText, in: .circle)
                    .offset(y: Self.radius + 58)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Hold role")
    }

    private func choice(_ quadrant: HoldQuadrant, x: CGFloat, y: CGFloat) -> some View {
        let isCurrent = current == quadrant
        return Button { choose(quadrant) } label: {
            HStack(spacing: BWSpace.xs) {
                Circle().fill(HoldPalette.rgb(quadrant.colour)).frame(width: 10, height: 10)
                Text(quadrant.rawValue).bwFont(.chip)
            }
            .foregroundStyle(isCurrent ? Color.bwOnAccent : .bwTextHeading)
            .padding(.vertical, BWSpace.s)
            .padding(.horizontal, BWSpace.m)
            .background(isCurrent ? HoldPalette.rgb(quadrant.colour) : Color.bwBgSurfaceAlt, in: .capsule)
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.plain)
        .offset(x: x, y: y)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
