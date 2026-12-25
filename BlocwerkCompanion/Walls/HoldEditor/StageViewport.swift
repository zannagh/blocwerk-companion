import CoreGraphics

/// Where the panel photo lies in the editor's stage: how far it is zoomed in (1 shows all of it) and where its top left
/// corner is. Screen points are the stage's; photo points are 0..1 per axis.
struct StageViewport: Equatable, Sendable {
    static let maxZoom: CGFloat = 12
    /// A picked hold smaller than this on screen makes the photo come closer.
    static let smallHold: CGFloat = 26

    let photo: CGSize
    private(set) var view: CGSize
    private(set) var zoom: CGFloat = 1
    private(set) var origin = CGPoint.zero
    /// What the highlight's bar covers at the top.
    var obscuredTop: CGFloat = 0
    /// What a card covers at the bottom: the photo may be moved up past it.
    var obscuredBottom: CGFloat = 0

    /// The whole photo, centred.
    init(photo: CGSize, view: CGSize) {
        self.photo = photo
        self.view = view
        centre(CGPoint(x: 0.5, y: 0.5), at: CGPoint(x: view.width / 2, y: view.height / 2))
    }

    /// As the editor opens: the photo fills the height, centred.
    static func opening(photo: CGSize, view: CGSize) -> StageViewport {
        var viewport = StageViewport(photo: photo, view: view)
        viewport.zoom(to: view.height / max(viewport.size.height, 1), about: CGPoint(x: view.width / 2, y: view.height / 2))
        return viewport
    }

    /// The photo's size on screen.
    var size: CGSize {
        let fit = min(view.width / max(photo.width, 1), view.height / max(photo.height, 1))
        return CGSize(width: photo.width * fit * zoom, height: photo.height * fit * zoom)
    }

    var frame: CGRect {
        CGRect(origin: origin, size: size)
    }

    func screen(_ point: CGPoint) -> CGPoint {
        CGPoint(x: origin.x + point.x * size.width, y: origin.y + point.y * size.height)
    }

    func normalized(_ point: CGPoint) -> CGPoint {
        CGPoint(x: (point.x - origin.x) / max(size.width, 1), y: (point.y - origin.y) / max(size.height, 1))
    }

    /// Zooms so that the photo spot under `anchor` stays there.
    mutating func zoom(to target: CGFloat, about anchor: CGPoint) {
        let spot = normalized(anchor)
        zoom = min(max(target, 1), Self.maxZoom)
        origin = CGPoint(x: anchor.x - spot.x * size.width, y: anchor.y - spot.y * size.height)
        clamp()
    }

    mutating func pan(by delta: CGPoint) {
        origin.x += delta.x
        origin.y += delta.y
        clamp()
    }

    /// In a stage of another size: the same zoom and middle; where only the height changes (the options make way for a
    /// card) the photo does not move at all.
    mutating func resize(to newView: CGSize) {
        if newView.width == view.width {
            let shown = size.width
            view = newView
            zoom = min(max(zoom * shown / max(size.width, 1), 1), Self.maxZoom)
            clamp()
            return
        }
        let middle = normalized(CGPoint(x: view.width / 2, y: view.height / 2))
        view = newView
        centre(middle, at: CGPoint(x: view.width / 2, y: view.height / 2))
    }

    /// Once a card is gone or smaller: the photo comes down again over what it leaves empty.
    func covering() -> StageViewport {
        var next = self
        let room = view.height - obscuredBottom - size.height
        next.origin.y = max(origin.y, room < 0 ? room : room / 2)
        next.clamp()
        return next
    }

    /// Whether a hold (its box in photo points) is too small to work on, or not in sight.
    func needsFlight(to box: CGRect, small: CGFloat = smallHold) -> Bool {
        let shown = CGRect(origin: screen(box.origin), size: CGSize(width: box.width * size.width, height: box.height * size.height))
        let visible = CGRect(x: 0, y: obscuredTop, width: view.width, height: max(view.height - obscuredBottom - obscuredTop, 1))
        return max(shown.width, shown.height) < small || !visible.contains(CGPoint(x: shown.midX, y: shown.midY))
    }

    /// This viewport moved to a hold: in the middle of what is in sight, and closer when it is small. Never further away.
    func flying(to box: CGRect, small: CGFloat = smallHold) -> StageViewport {
        var next = self
        let side = max(box.width * size.width, box.height * size.height)
        if side < small {
            next.zoom = min(max(zoom * 2 * small / max(side, 1), zoom), Self.maxZoom)
        }
        let middle = CGPoint(x: view.width / 2, y: obscuredTop + max(view.height - obscuredBottom - obscuredTop, 1) / 2)
        next.centre(CGPoint(x: box.midX, y: box.midY), at: middle)
        return next
    }

    /// A step of the way to `target`, for flying there.
    func interpolated(to target: StageViewport, at progress: CGFloat) -> StageViewport {
        var next = target
        next.zoom = zoom * pow(target.zoom / zoom, progress)
        // The corner goes as far as the zoom has come, so every spot runs straight to its place.
        let share = target.zoom == zoom ? progress : (next.zoom - zoom) / (target.zoom - zoom)
        next.origin = CGPoint(x: origin.x + (target.origin.x - origin.x) * share, y: origin.y + (target.origin.y - origin.y) * share)
        return next
    }

    /// The transform that puts a layer the size of the stage (or centred on it), drawn for `drawn`, where this viewport
    /// shows the photo. It works about the layer's middle, as a view's transform does.
    func transform(from drawn: StageViewport) -> CGAffineTransform {
        let k = zoom / drawn.zoom
        return CGAffineTransform(
            a: k, b: 0, c: 0, d: k,
            tx: origin.x - k * drawn.origin.x - (1 - k) * view.width / 2,
            ty: origin.y - k * drawn.origin.y - (1 - k) * view.height / 2)
    }

    private mutating func centre(_ spot: CGPoint, at point: CGPoint) {
        origin = CGPoint(x: point.x - spot.x * size.width, y: point.y - spot.y * size.height)
        clamp()
    }

    /// Each edge of the photo can be brought to the middle of the stage, at every zoom, so what lies on an edge can be
    /// worked on with room around it. Behind a card the middle is that of what is left in sight.
    private mutating func clamp() {
        let shown = size
        let middle = CGPoint(x: view.width / 2, y: view.height / 2)
        origin.x = min(max(origin.x, middle.x - shown.width), middle.x)
        origin.y = min(max(origin.y, max(view.height - obscuredBottom, 1) / 2 - shown.height), middle.y)
    }
}
