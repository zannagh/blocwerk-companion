import CoreGraphics

/// Where a swipe-to-delete row is: its offset and whether the bin shows. The view feeds it the pan's events; a pan
/// the system cancels (a scroll took over, the swipe back started) puts the row back where it was.
struct SwipeRowState: Equatable {
    private(set) var offset: CGFloat = 0
    private(set) var isOpen = false
    var reveal: CGFloat = SwipeRowMath.reveal

    mutating func changed(_ translation: CGFloat) {
        offset = SwipeRowMath.offset(translation: translation, wasOpen: isOpen, reveal: reveal)
    }

    mutating func ended(_ translation: CGFloat, velocity: CGFloat) {
        settle(open: SwipeRowMath.opens(translation: translation, velocity: velocity, wasOpen: isOpen, reveal: reveal))
    }

    mutating func cancelled() {
        settle(open: isOpen)
    }

    mutating func settle(open: Bool) {
        isOpen = open
        offset = open ? -reveal : 0
    }
}
