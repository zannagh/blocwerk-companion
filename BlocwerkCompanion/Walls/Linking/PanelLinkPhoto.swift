import SwiftUI

/// One panel photo of the link tool, zoomable, with its holds outlined by their link state: blue not linked, green
/// linked (with its mark), red and dashed when linked to more than one hold of the other photo. A tap picks the hold
/// under it; the picked hold and the shown link are drawn thicker.
struct PanelLinkPhoto: View {
    let wallId: UUID
    let side: PanelLinkSide
    let model: PanelLinkModel

    @State private var zoom: CGFloat = 1

    var body: some View {
        if let panel = model.panel(side) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text("\(side == .left ? "First" : "Second") photo: \(PanelLinkText.panelName(panel)) — tap a hold")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                WallPhoto(wallId: wallId, sha: panel.sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card) { photo in
                    ZoomableArea(aspect: photo.size.width / max(photo.size.height, 1), zoom: $zoom) { size in
                        Image(uiImage: photo)
                            .resizable()
                            .overlay { overlay(in: size) }
                    }
                }
                .clipShape(.rect(cornerRadius: BWRadius.card))
            }
        }
    }

    private func overlay(in size: CGSize) -> some View {
        let holds = model.holds(side)
        let shown = model.preview?.pair
        return Canvas { context, _ in
            for hold in holds {
                let path = HoldOutline.path(EditedHold(hold), in: size)
                let state = model.state(hold.id)
                let strong = hold.id == model.pick(side) || shown?.involves(hold.id) == true
                let color = hold.id == model.pick(side) ? Color.bwAccent : Self.color(state)
                context.fill(path, with: .color(color.opacity(strong ? 0.3 : 0.12)), style: FillStyle(eoFill: true))
                context.stroke(path, with: .color(color), style: StrokeStyle(
                    lineWidth: strong ? 3 : state == .unlinked ? 1 : 2, dash: state == .double ? [5, 3] : []))
                if let badge = badge(hold) {
                    let point = CGPoint(x: hold.x * size.width, y: (hold.y - hold.radius) * size.height - 8)
                    context.draw(Text(badge).font(.caption2.bold()).foregroundStyle(color), at: point)
                }
            }
        }
        .contentShape(.rect)
        .gesture(SpatialTapGesture().onEnded { tap($0.location, in: size, holds: holds) })
        .accessibilityLabel("\(model.panel(side).map(PanelLinkText.panelName) ?? "Panel") with \(holds.count) holds")
        .accessibilityAddTraits(.allowsDirectInteraction)
    }

    /// The shown link's number on both its holds, else the hold's own mark.
    private func badge(_ hold: PanelHold) -> String? {
        if let preview = model.preview, preview.pair.involves(hold.id) {
            return "#\(preview.number)"
        }
        return model.mark(hold.id, on: side)
    }

    private func tap(_ point: CGPoint, in size: CGSize, holds: [PanelHold]) {
        let x = point.x / max(size.width, 1)
        let y = point.y / max(size.height, 1)
        let hit = holds.map { EditedHold($0) }.filter { $0.contains(x: x, y: y) }.min { $0.radius < $1.radius }
        if let hit {
            model.tap(hit.id, on: side)
        }
    }

    static func color(_ state: PanelLinkState) -> Color {
        switch state {
        case .unlinked: .bwInfoText
        case .linked: .bwSuccessText
        case .double: .bwDangerText
        }
    }
}
