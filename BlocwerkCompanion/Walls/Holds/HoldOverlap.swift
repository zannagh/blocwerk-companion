import CoreGraphics

/// Whether two holds of one photo lie substantially on top of each other: they share at least 30 % of the smaller
/// one's area (the web's `HoldOutlineOverlap`). Holds that only touch or graze do not count.
enum HoldOverlap {
    static let share = 0.3
    /// Points looked at along each side of the smaller hold's box: fine enough for outlines on a photo.
    private static let steps = 32

    static func isSubstantial(_ a: HoldsDocumentHold, _ b: HoldsDocumentHold) -> Bool {
        guard a.box.intersects(b.box) else {
            return false
        }
        let first = count(in: a.box, of: a, sharedWith: b)
        let second = count(in: b.box, of: b, sharedWith: a)
        let smaller = first.area <= second.area ? first : second
        return smaller.area > 0 && smaller.shared >= share * smaller.area
    }

    /// The hold's area and the part of it the other one covers too, by sampling its box.
    private static func count(
        in box: CGRect, of hold: HoldsDocumentHold, sharedWith other: HoldsDocumentHold
    ) -> (area: Double, shared: Double) {
        var own = 0, both = 0
        for row in 0..<steps {
            for column in 0..<steps {
                let point = CGPoint(
                    x: box.minX + (Double(column) + 0.5) / Double(steps) * box.width,
                    y: box.minY + (Double(row) + 0.5) / Double(steps) * box.height)
                if hold.covers(point) {
                    own += 1
                    both += other.covers(point) ? 1 : 0
                }
            }
        }
        let cell = box.width * box.height / Double(steps * steps)
        return (Double(own) * cell, Double(both) * cell)
    }
}
