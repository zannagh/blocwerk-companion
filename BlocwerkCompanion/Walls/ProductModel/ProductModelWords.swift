import Foundation

/// The words of the shape's page.
enum ProductModelWords {
    static let loading = "Loading the 3D shape."
    static let slow = "Still loading. The connection is slow."
    static let hint = "Turn with one finger, pinch to come closer."
    static let shown = "3D shape shown."
    static let turnedLeft = "Turned left."
    static let turnedRight = "Turned right."
    static let moreFromAbove = "Seen more from above."
    static let moreFromBelow = "Seen more from below."
    static let closer = "Closer."
    static let farther = "Farther."

    static func failure(_ error: ProductModelLoadError) -> String {
        switch error {
        case .gone: "This 3D shape is no longer there."
        case .damaged: "The 3D shape could not be shown."
        case .notSaved: "Not saved on this iPhone yet. Open it once with a network."
        case .failed: "The 3D shape could not be loaded."
        }
    }

    /// "22.4 x 9.1 x 4.0 cm", largest first; nil when the numbers are no hold's.
    static func size(_ metres: SIMD3<Float>) -> String? {
        let sides = [metres.x, metres.y, metres.z].sorted(by: >)
        guard sides[0] >= 0.005, sides[0] <= 2 else {
            return nil
        }
        let format = Locale(identifier: "en_US_POSIX")
        return sides.map { String(format: "%.1f", locale: format, $0 * 100) }.joined(separator: " x ") + " cm"
    }
}
