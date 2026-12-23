import SwiftUI

/// The tapped hold over the wall's photo: its outline, darker what sits on it or overlaps it, dashed the hold it sits
/// on, and a chip that says what it is and how many boulders use it (the web's `hold-tap.js`). It takes no touch.
struct HoldTapLayer: View {
    let pick: HoldTapPick
    let size: CGSize
    /// What lies over the photo, for the chip to keep clear of.
    let buttons: HoldTapButtons

    @Environment(\.zoomViewport) private var viewport
    @State private var chip = CGSize.zero
    /// The size of "Last generation · needs update", growing with the text.
    @ScaledMetric(relativeTo: .caption) private var noticeWidth = 216.0
    @ScaledMetric(relativeTo: .caption) private var noticeHeight = 26.0

    var body: some View {
        ZStack {
            Canvas { context, size in
                if let base = pick.base {
                    HoldShine.stroke(
                        HoldOutline.path(for: base, in: size), colour: HoldTapPick.hex(base.color), plain: true, in: &context)
                }
                HoldShine.stroke(
                    HoldOutline.path(for: pick.hold, in: size), colour: HoldTapPick.hex(pick.hold.color), plain: false,
                    in: &context)
                for hold in pick.over {
                    HoldShine.strokeDark(
                        HoldOutline.path(for: hold, in: size), colour: HoldTapPick.hex(hold.color), in: &context)
                }
            }
            label
                .fixedSize(horizontal: false, vertical: true)
                // The label's own size: the frame around it takes all the width it may have.
                .onGeometryChange(for: CGSize.self) { $0.size } action: { chip = $0 }
                .frame(maxWidth: HoldTapChip.maxWidth(in: frame(of: viewport.visible)))
                .opacity(chip == .zero || pick.words.isEmpty ? 0 : 1)
                .position(place)
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var place: CGPoint {
        let visible = frame(of: viewport.visible)
        return HoldTapChip.centre(
            of: chip, hold: frame(of: pick.hold.box), visible: visible,
            buttons: buttons.frames(in: visible, notice: CGSize(width: noticeWidth, height: noticeHeight)))
    }

    private var label: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(HoldPalette.rgb(HoldTapPick.hex(pick.hold.color)))
                .overlay { Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1) }
                .frame(width: 11, height: 11)
            Text(pick.words)
                .bwFont(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                // The photo is small on an iPhone: larger letters would cover it.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 10)
        .background(Color(red: 18 / 255, green: 18 / 255, blue: 22 / 255).opacity(0.88), in: .rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.22)) }
    }

    /// A part of the photo in the layer's own points.
    private func frame(of part: CGRect) -> CGRect {
        CGRect(
            x: part.minX * size.width, y: part.minY * size.height, width: part.width * size.width,
            height: part.height * size.height)
    }
}
