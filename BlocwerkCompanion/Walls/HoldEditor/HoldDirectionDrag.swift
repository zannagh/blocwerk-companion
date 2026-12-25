import CoreGraphics
import Foundation

/// A finger on the photo that gives a hold a direction.
struct HoldDirectionDrag {
    /// Shorter than this on the screen means no direction.
    static let shortest: CGFloat = 12

    let direction: HoldDirection
    /// The hold as it was when the finger came down.
    let hold: EditedHold
    /// Where it came down, 0..1 of the photo.
    let start: CGPoint
    /// The finger is far enough for a direction.
    var isSet = false

    /// What the finger at `point` means on a photo shown at `photo`: a pull runs from the hold's centre to it, a squeeze from
    /// where it came down; nil while that is too short. Kept in the photo's fractions, so it points the way seen.
    func value(at point: CGPoint, on photo: CGSize) -> DocumentPoint? {
        let from = direction == .pull ? CGPoint(x: hold.x, y: hold.y) : start
        let dx = point.x - from.x
        let dy = point.y - from.y
        // A hair less, so that a drag of exactly this length counts.
        guard hypot(dx * photo.width, dy * photo.height) > Self.shortest - 1e-6 else {
            return nil
        }
        return direction.stored(dx: dx, dy: dy, radius: hold.radius)
    }
}
