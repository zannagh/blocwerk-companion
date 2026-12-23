import SwiftUI

/// Pinch, drag and double-tap zoom over a photo of a known aspect. The content is laid out at the zoomed size (not
/// scaled), so the hold overlay and the outlines stay sharp. Dragging only takes over while zoomed in, so the page
/// still scrolls.
struct ZoomableArea<Content: View>: View {
    let aspect: CGFloat
    @Binding var zoom: CGFloat
    /// The magnifier is up: a drag moves the lens, not the photo.
    var locksPan = false
    /// A single tap: the content's point under it (as shares) and the content's size. It waits until no second tap
    /// follows, so a double tap only zooms.
    var onTap: ((CGPoint, CGSize) -> Void)?
    @ViewBuilder var content: (CGSize) -> Content

    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag = CGSize.zero
    @State private var offset = CGSize.zero

    private static var maxZoom: CGFloat { 5 }

    var body: some View {
        GeometryReader { proxy in
            let base = proxy.size
            let scale = min(max(zoom * pinch, 1), Self.maxZoom)
            let size = CGSize(width: base.width * scale, height: base.height * scale)
            let shift = Self.clamped(offset + drag, base: base, size: size)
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
            .onTapGesture(count: 2) { toggle(base: base) }
            .gesture(
                SpatialTapGesture().onEnded { tap in
                    onTap?(ZoomViewport.of(base: base, size: size, offset: shift).share(at: tap.location, in: base), size)
                }, including: onTap == nil ? .subviews : .all)
        }
        .aspectRatio(aspect, contentMode: .fit)
        .clipped()
        .accessibilityZoomAction { action in
            zoom = min(max(zoom * (action.direction == .zoomIn ? 1.5 : 1 / 1.5), 1), Self.maxZoom)
        }
    }

    private func magnify(base: CGSize) -> some Gesture {
        MagnifyGesture()
            .updating($pinch) { value, state, _ in state = value.magnification }
            .onEnded { value in
                zoom = min(max(zoom * value.magnification, 1), Self.maxZoom)
                offset = Self.clamped(offset, base: base, size: base * zoom)
            }
    }

    private func pan(base: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($drag) { value, state, _ in state = value.translation }
            .onEnded { value in
                offset = Self.clamped(offset + value.translation, base: base, size: base * zoom)
            }
    }

    private func toggle(base: CGSize) {
        withAnimation(.easeOut(duration: 0.2)) {
            zoom = zoom > 1 ? 1 : 2.5
            offset = .zero
        }
    }

    /// Keeps the zoomed photo covering the frame.
    static func clamped(_ offset: CGSize, base: CGSize, size: CGSize) -> CGSize {
        let limit = CGSize(width: max(size.width - base.width, 0) / 2, height: max(size.height - base.height, 0) / 2)
        return CGSize(
            width: min(max(offset.width, -limit.width), limit.width),
            height: min(max(offset.height, -limit.height), limit.height))
    }
}

private extension CGSize {
    static func + (lhs: CGSize, rhs: CGSize) -> CGSize {
        CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
    }

    static func * (lhs: CGSize, rhs: CGFloat) -> CGSize {
        CGSize(width: lhs.width * rhs, height: lhs.height * rhs)
    }
}
