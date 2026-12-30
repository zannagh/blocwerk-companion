import CoreGraphics
import Foundation

/// The direction a climber would pull on a hold, as an offset in shares of the photo.
enum RecognitionPull: Equatable, Sendable {
    case sure(CGVector)
    /// A guess: drawn dashed.
    case unsure(CGVector)
    /// Nobody can tell: drawn as a question mark.
    case unknown
}

/// A found hold or volume as far as it is known. All places are shares of the photo, 0 to 1 across and down.
struct RecognitionHold: Equatable, Identifiable, Sendable {
    let id: Int
    var box: CGRect
    var isVolume = false
    /// Its outline was looked for. Without one it stays a circle.
    var isTraced = false
    var outline: [CGPoint]?
    /// The outline's inner rings.
    var holes: [[CGPoint]] = []
    /// The colour key, when it is clear.
    var color: String?
    var pull: RecognitionPull?

    /// The outline on a photo of this size, else the circle the hold is stored as.
    func shape(in size: CGSize) -> [CGPoint] {
        if let outline, outline.count >= 3 {
            return outline.map { RecognitionGeometry.point($0, in: size) }
        }
        let (centre, radius) = (centre(in: size), radius(in: size))
        return (0..<24).map { step in
            let angle = Double(step) / 24 * 2 * .pi
            return CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
        }
    }

    func centre(in size: CGSize) -> CGPoint {
        RecognitionGeometry.point(CGPoint(x: box.midX, y: box.midY), in: size)
    }

    /// Half the longer side.
    func radius(in size: CGSize) -> Double {
        max(box.width * size.width, box.height * size.height) / 2
    }
}
