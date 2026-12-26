import SwiftUI

/// The web's radial classify menu, at the tapped hold: Top above, Start below, Middle right, Foot left, × in the
/// middle cancels; a hold already in the boulder gets a bin at the lower left to remove it (the web's is below, which a
/// low photo cuts off). It stays inside what the zoomed photo shows.
struct ClassifyMenu: View {
    /// Where the hold was tapped, in the photo's drawn size.
    let point: CGPoint
    let size: CGSize
    let current: HoldQuadrant?
    let choose: (HoldQuadrant) -> Void
    let remove: () -> Void
    let cancel: () -> Void

    @Environment(\.zoomViewport) private var viewport

    private static let radius: CGFloat = 58
    private static let bin: CGFloat = 64
    /// Half the menu's width and height, with a little air.
    static let reach: CGFloat = 92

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
            Button(action: cancel) {
                icon("xmark").font(.system(size: 18, weight: .bold))
            }
            .foregroundStyle(.bwTextSecondary)
            .accessibilityLabel("Cancel")
            if current != nil {
                Button(action: remove) {
                    icon("trash").font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(.white)
                .background(.bwDangerText, in: .circle)
                .accessibilityLabel("Remove from boulder")
                .offset(x: -Self.bin, y: Self.bin)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Hold role")
        .position(Self.centre(for: point, in: size, visible: viewport.visible))
    }

    /// The menu's middle: at the tap, moved so far that the whole menu lies in the visible part of the photo (`visible`,
    /// as shares of `size`); in the middle of a part that is too small for it.
    static func centre(for point: CGPoint, in size: CGSize, visible: CGRect) -> CGPoint {
        func along(_ value: CGFloat, from: CGFloat, to: CGFloat) -> CGFloat {
            to - from < 2 * reach ? (from + to) / 2 : min(max(value, from + reach), to - reach)
        }
        return CGPoint(
            x: along(point.x, from: visible.minX * size.width, to: visible.maxX * size.width),
            y: along(point.y, from: visible.minY * size.height, to: visible.maxY * size.height))
    }

    /// An icon that takes taps on its whole circle, not only on the symbol.
    private func icon(_ symbol: String) -> some View {
        Image(systemName: symbol).frame(width: 44, height: 44).contentShape(.circle)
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
