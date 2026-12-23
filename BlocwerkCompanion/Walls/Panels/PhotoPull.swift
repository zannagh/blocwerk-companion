import CoreGraphics

/// Where a zoomable photo stands, through a one-finger drag, a two-finger pull and a pinch that overlap and end in
/// any order.
struct PhotoPull {
    /// Where the photo rests; the running gesture's way comes on top (`shift`).
    private(set) var offset = CGSize.zero
    private(set) var isPulling = false
    /// The two fingers' way so far.
    private var way = CGSize.zero
    /// A pinch put the photo back into its frame: the rest of this pull no longer moves it.
    private var isDropped = false
    /// A pull took over from this drag, whose finger may stay down longer: it no longer moves the photo.
    private var isDragSpent = false

    /// The photo's place right now. The drag's finger is one of the pull's two, so only one of them counts.
    func shift(drag: CGSize?) -> CGSize {
        if isPulling {
            return isDropped ? offset : Self.sum(offset, way)
        }
        return isDragSpent ? offset : Self.sum(offset, drag ?? .zero)
    }

    /// The two fingers moved. True when the pull begins with it; it then goes on from where the drag has come to.
    mutating func pulled(_ way: CGSize, drag: CGSize?, clamp: (CGSize) -> CGSize) -> Bool {
        let begins = !isPulling
        if begins {
            offset = clamp(shift(drag: drag))
            isPulling = true
            isDropped = false
            isDragSpent = true
        }
        self.way = way
        return begins
    }

    /// One of the two fingers is up; `drag` is the one-finger drag still running, if any.
    mutating func pullEnded(drag: CGSize?, clamp: (CGSize) -> CGSize) {
        guard isPulling else {
            return
        }
        offset = clamp(shift(drag: nil))
        isPulling = false
        way = .zero
        isDragSpent = drag != nil
    }

    /// The drag's finger is up after this way.
    mutating func dragEnded(_ drag: CGSize, clamp: (CGSize) -> CGSize) {
        guard !isPulling, !isDragSpent else {
            return
        }
        offset = clamp(Self.sum(offset, drag))
    }

    /// No drag runs any more (also when the system took it): the next one counts again.
    mutating func dragIsOver() {
        if !isPulling {
            isDragSpent = false
        }
    }

    /// The pinch is over. During a pull the pull's end clamps.
    mutating func pinchEnded(clamp: (CGSize) -> CGSize) {
        if !isPulling {
            offset = clamp(offset)
        }
    }

    /// Puts the photo back into its frame, also for the rest of a running pull.
    mutating func reset() {
        offset = .zero
        isDropped = isPulling
    }

    private static func sum(_ lhs: CGSize, _ rhs: CGSize) -> CGSize {
        CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
    }
}
