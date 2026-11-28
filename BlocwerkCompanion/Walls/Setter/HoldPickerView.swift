import SwiftUI

/// The setter's hold picker on the panel grid: one panel at a time with chevrons, pinch and pan, tap a hold to
/// choose its role in the radial menu, and the count of picked holds below.
struct HoldPickerView: View {
    let model: BoulderEditorModel
    let grid: WallPanelGrid

    @State private var panel: WallPanel?
    @State private var tapped: (hold: HoldsDocumentHold, at: CGPoint)?
    @State private var zoom: CGFloat = 1

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let shown = panel ?? model.start ?? grid.first {
                ZStack {
                    photo(of: shown)
                    PanelControls(
                        panel: shown, isWallView: false, showsAllHolds: .constant(false),
                        step: { grid.neighbour(of: shown, dCol: $0, dRow: $1) },
                        go: { next in
                            panel = next
                            tapped = nil
                            zoom = 1
                        })
                }
                .clipShape(.rect(cornerRadius: BWRadius.card))
            }
            Text("\(model.picks.count) selected · tap a hold to choose its role")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private func photo(of shown: WallPanel) -> some View {
        WallPhoto(
            wallId: model.wallId, sha: shown.sha, widths: zoom > 1.5 ? WallPhotoWidths.zoomed : WallPhotoWidths.panel
        ) { image in
            ZoomableArea(aspect: image.size.width / max(image.size.height, 1), zoom: $zoom) { size in
                let holds = grid.pickable(on: shown, keeping: Set(model.picks.keys))
                ZStack {
                    Image(uiImage: image).resizable()
                    PickerOverlay(holds: holds, picks: model.picks, footColour: model.footColorOnly, tapped: tapped?.hold.id)
                        .frame(width: size.width, height: size.height)
                        .contentShape(.rect)
                        .onTapGesture(coordinateSpace: .local) { point in
                            tapped = PickerOverlay.hold(at: point, in: size, among: holds).map { ($0, point) }
                        }
                    if let tapped {
                        menu(for: tapped.hold, at: tapped.at, in: size)
                    }
                }
                .onAppear {
                    if DebugLaunch.setterTapsFirst, tapped == nil, let first = holds.first {
                        tapped = (first, CGPoint(x: first.x * size.width, y: first.y * size.height))
                    }
                }
            }
            .id(shown)
        }
        .frame(minHeight: 160)
        .accessibilityLabel("Wall panel \(shown.col),\(shown.row)")
    }

    private func menu(for hold: HoldsDocumentHold, at point: CGPoint, in size: CGSize) -> some View {
        ClassifyMenu(
            current: model.picks[hold.id].map(HoldQuadrant.init),
            choose: { quadrant in
                model.choose(quadrant, for: hold.id)
                tapped = nil
            },
            remove: {
                model.remove(hold.id)
                tapped = nil
            },
            cancel: { tapped = nil })
        .position(
            x: min(max(point.x, 92), max(size.width - 92, 92)),
            y: min(max(point.y, 92), max(size.height - 92, 92)))
    }
}
