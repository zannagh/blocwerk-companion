import Foundation

/// The wall's angle as a scan measured it, next to the angle that was set: one line per measured, climbable
/// segment, in the web's words. A wall no scan measured, or an older server's document, gives no line.
enum WallMeasuredAngles {
    /// A measurement further from vertical than this, in degrees, is no wall angle: it is not shown.
    static let limit = 180.0

    static func lines(for wall: WallDocument) -> [String] {
        let measured = (wall.segments ?? []).compactMap { segment -> (WallDocumentSegment, String)? in
            guard segment.kind == WallDocumentSegment.wallKind, let words = segment.measuredAngle.flatMap(words) else {
                return nil
            }
            return (segment, words)
        }
        return measured.map { segment, words in
            // A segment is named only among several: a one-plane wall has just "its" angle.
            let subject = measured.count > 1 ? segment.name : "Wall angle"
            return "\(subject): set \(segment.angle)° · measured \(words)"
        }
    }

    /// `MeasuredAngleText`'s words inside a sentence ("vertical", "8° slab", "44°, overhang"), for the angle rounded
    /// once to a whole degree. Nil for a value that is no number or beyond `limit`, which could not be an `Int` at all.
    static func words(_ angle: Double) -> String? {
        guard angle.isFinite, abs(angle) <= limit else {
            return nil
        }
        return MeasuredAngleText.text(Int(angle.rounded())).lowercased()
    }
}
