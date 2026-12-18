import Foundation

/// The wall's angle as a scan measured it, next to the angle that was set: one line per measured, climbable
/// segment, in the web's words. A wall no scan measured, or an older server's document, gives no line.
enum WallMeasuredAngles {
    static func lines(for wall: WallDocument) -> [String] {
        let measured = (wall.segments ?? []).compactMap { segment -> (WallDocumentSegment, Double)? in
            guard segment.kind == WallDocumentSegment.wallKind, let angle = segment.measuredAngle, angle.isFinite else {
                return nil
            }
            return (segment, angle)
        }
        return measured.map { segment, angle in
            // A segment is named only among several: a one-plane wall has just "its" angle.
            let subject = measured.count > 1 ? segment.name : "Wall angle"
            return "\(subject): set \(segment.angle)° · measured \(words(angle))"
        }
    }

    /// `MeasuredAngleText`'s words inside a sentence ("vertical", "8° slab", "44°, overhang").
    static func words(_ angle: Double) -> String {
        MeasuredAngleText.text(Int(angle.rounded())).lowercased()
    }
}
