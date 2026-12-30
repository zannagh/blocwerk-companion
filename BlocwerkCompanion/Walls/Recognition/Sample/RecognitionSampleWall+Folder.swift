#if DEBUG
import ImageIO
import UIKit

extension RecognitionSampleWall {
    /// One line of `holds.txt`: a place and a radius in shares of the photo, a colour, and the outline as offsets.
    private struct Line: Decodable {
        struct Offset: Decodable {
            let Dx: Double
            let Dy: Double
        }

        let x: Double
        let y: Double
        let r: Double
        let c: String?
        let s: String?
    }

    /// A real photo, `wall.jpg`, with what was found on it, `holds.txt`. Its pull directions are made up all the same.
    init?(folder: URL) {
        let photo = folder.appending(path: "wall.jpg")
        guard let text = try? String(contentsOf: folder.appending(path: "holds.txt"), encoding: .utf8),
              let source = CGImageSourceCreateWithURL(photo as CFURL, nil),
              let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = facts[kCGImagePropertyPixelWidth] as? Double, let height = facts[kCGImagePropertyPixelHeight] as? Double
        else {
            return nil
        }
        var random = Seeded(state: 5)
        (size, self.photo) = (CGSize(width: width, height: height), photo)
        holds = text.split(separator: "\n").compactMap { row in
            guard let line = try? JSONDecoder().decode(Line.self, from: Data(row.utf8)),
                  let offsets = try? JSONDecoder().decode([Line.Offset].self, from: Data((line.s ?? "[]").utf8)), offsets.count > 2
            else {
                return nil
            }
            let way = .pi / 2 + random.next(-0.5...0.5)
            let doubt = random.next(0...1)
            return Hold(
                centre: CGPoint(x: line.x * width, y: line.y * height), radius: line.r * width, color: line.c,
                pull: CGVector(dx: cos(way), dy: sin(way)), certainty: doubt < 0.03 ? 1 : doubt < 0.15 ? 4 : 12,
                outline: offsets.map { CGPoint(x: (line.x + $0.Dx) * width, y: (line.y + $0.Dy) * height) })
        }
    }
}
#endif
