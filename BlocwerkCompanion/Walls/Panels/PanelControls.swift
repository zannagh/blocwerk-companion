import SwiftUI

/// The buttons over a panel photo: chevrons to the neighbours, "Show all holds" on the wall view, and the chip of a
/// panel that lags the wall's generation.
struct PanelControls: View {
    let panel: WallPanel
    let isWallView: Bool
    /// Room at the trailing edge for the pencil to the hold editor.
    var noticeRoom: CGFloat = 0
    @Binding var showsAllHolds: Bool
    let step: (Int, Int) -> WallPanel?
    let go: (WallPanel) -> Void

    private static let directions: [(Edge, Int, Int, String, String)] = [
        (.leading, -1, 0, "chevron.left", "Panel to the left"),
        (.trailing, 1, 0, "chevron.right", "Panel to the right"),
        (.top, 0, -1, "chevron.up", "Panel above"),
        (.bottom, 0, 1, "chevron.down", "Panel below"),
    ]

    var body: some View {
        ZStack {
            ForEach(Self.directions, id: \.3) { edge, dCol, dRow, symbol, title in
                if let next = step(dCol, dRow) {
                    Button(title, systemImage: symbol) { go(next) }
                        .labelStyle(.iconOnly)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.45), in: .circle)
                        .padding(BWSpace.m)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Self.alignment(edge))
                }
            }
            if panel.isOutdated {
                Label("Last generation · needs update", systemImage: "exclamationmark.triangle")
                    .bwFont(.caption)
                    .foregroundStyle(.bwWarningText)
                    .padding(.vertical, BWSpace.xs)
                    .padding(.horizontal, BWSpace.l)
                    .background(.bwWarningBg, in: .capsule)
                    .padding(BWSpace.m)
                    .padding(.trailing, noticeRoom)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            if isWallView {
                showAllButton
                    .padding(BWSpace.m)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
        }
    }

    private var showAllButton: some View {
        Button("Show all holds", systemImage: "circle.hexagongrid") { showsAllHolds.toggle() }
            .labelStyle(.iconOnly)
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(showsAllHolds ? Color.bwOnAccent : .bwTextHeading)
            .frame(width: 38, height: 38)
            .background(showsAllHolds ? Color.bwAccentFill : .bwBgSurface, in: .circle)
            .overlay { Circle().strokeBorder(.bwBorder) }
            .bwShadow(.md)
            .accessibilityAddTraits(showsAllHolds ? .isSelected : [])
    }

    private static func alignment(_ edge: Edge) -> Alignment {
        switch edge {
        case .leading: .leading
        case .trailing: .trailing
        case .top: .top
        case .bottom: .bottom
        }
    }
}
