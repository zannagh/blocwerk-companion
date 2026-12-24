import SwiftUI

/// Pinch, drag and double-tap zoom over a photo of a known aspect. The content is laid out at the zoomed size (not
/// scaled), so the hold overlay and the outlines stay sharp. Dragging only takes over while zoomed in, so the page
/// still scrolls.
struct ZoomableArea<Content: View>: View {
    let aspect: CGFloat
    @Binding var zoom: CGFloat
    /// The magnifier is up: a drag moves the lens, not the photo.
    var locksPan = false
    /// Lets the photo be pulled so far that each of its edges reaches the middle: what lies at an edge can then be seen
    /// in a magnifier that stands above the finger. With two fingers at any zoom, with one while zoomed in.
    var pulls = false
    /// A pull with two fingers began or ended: the page around must not scroll along.
    var onPull: ((Bool) -> Void)?
    /// A single tap: the content's point under it (as shares) and the content's size. It waits until no second tap
    /// follows, so a double tap only zooms.
    var onTap: ((CGPoint, CGSize) -> Void)?
    @ViewBuilder var content: (CGSize) -> Content

    @GestureState private var pinch: CGFloat = 1
    /// The one-finger drag's way so far; nil while none runs.
    @GestureState private var drag: CGSize?
    @State private var place = PhotoPull()

    private static var maxZoom: CGFloat { 5 }

    /// Where a pinch leaves the zoom. Just above the whole photo counts as the whole photo: the eye sees no difference,
    /// but the page would not scroll.
    static func settled(_ zoom: CGFloat) -> CGFloat {
        zoom < 1.05 ? 1 : min(zoom, maxZoom)
    }

    var body: some View {
        GeometryReader { proxy in
            let base = proxy.size
            let scale = min(max(zoom * pinch, 1), Self.maxZoom)
            let size = CGSize(width: base.width * scale, height: base.height * scale)
            let shift = clamp(base: base, size: size)(place.shift(drag: drag))
            ZStack {
                content(size)
                    .frame(width: size.width, height: size.height)
                    .environment(\.zoomViewport, .of(base: base, size: size, offset: shift))
                    .offset(shift)
            }
            .frame(width: base.width, height: base.height)
            .contentShape(.rect)
            .gesture(magnify(base: base))
            .simultaneousGesture(pan(base: base), including: zoom > 1 && !locksPan ? .all : .subviews)
            .gesture(twoFingers(base: base, size: size))
            .onTapGesture(count: 2) { toggle(base: base) }
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    onTap?(ZoomViewport.of(base: base, size: size, offset: shift).share(at: tap.location, in: base), size)
                }, including: onTap == nil ? .subviews : .all)
        }
        .aspectRatio(aspect, contentMode: .fit)
        .clipped()
        .onChange(of: drag == nil) { _, isOver in
            if isOver {
                place.dragIsOver()
            }
        }
        .accessibilityZoomAction { action in
            zoom = Self.settled(zoom * (action.direction == .zoomIn ? 1.5 : 1 / 1.5))
            if zoom == 1 {
                place.reset()
            }
        }
    }

    private func magnify(base: CGSize) -> some Gesture {
        MagnifyGesture()
            .updating($pinch) { value, state, _ in state = value.magnification }
            .onEnded { value in
                let was = zoom
                zoom = Self.settled(zoom * value.magnification)
                // Zoomed all the way out, the photo sits in its frame again.
                if was > 1 && zoom == 1 {
                    place.reset()
                } else {
                    place.pinchEnded(clamp: clamp(base: base, size: base * zoom))
                }
            }
    }

    private func twoFingers(base: CGSize, size: CGSize) -> TwoFingerPan {
        TwoFingerPan(
            isEnabled: pulls && !locksPan,
            changed: { way in
                if place.pulled(way, drag: drag, clamp: clamp(base: base, size: size)) {
                    onPull?(true)
                }
            },
            ended: {
                place.pullEnded(drag: drag, clamp: clamp(base: base, size: size))
                onPull?(false)
            })
    }

    private func pan(base: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($drag) { value, state, _ in state = value.translation }
            .onEnded { value in
                place.dragEnded(value.translation, clamp: clamp(base: base, size: base * zoom))
            }
    }

    private func toggle(base: CGSize) {
        withAnimation(.easeOut(duration: 0.2)) {
            zoom = zoom > 1 ? 1 : 2.5
            place.reset()
        }
    }

    private func clamp(base: CGSize, size: CGSize) -> (CGSize) -> CGSize {
        { Self.clamped($0, base: base, size: size, pulls: pulls) }
    }

    /// Keeps the zoomed photo covering the frame, or with `pulls` at least its middle.
    static func clamped(_ offset: CGSize, base: CGSize, size: CGSize, pulls: Bool = false) -> CGSize {
        let slack = pulls ? base * 0.5 : .zero
        let limit = CGSize(
            width: max(size.width - base.width, 0) / 2 + slack.width, height: max(size.height - base.height, 0) / 2 + slack.height)
        return CGSize(
            width: min(max(offset.width, -limit.width), limit.width),
            height: min(max(offset.height, -limit.height), limit.height))
    }
}

private extension CGSize {
    static func * (lhs: CGSize, rhs: CGFloat) -> CGSize {
        CGSize(width: lhs.width * rhs, height: lhs.height * rhs)
    }
}
