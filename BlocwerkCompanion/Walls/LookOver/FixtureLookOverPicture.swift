#if DEBUG
import UIKit

/// The debug look-over's pictures, drawn here: a hold of the finding's colour, outlined, among its neighbours.
enum FixtureLookOverPicture {
    static func png(colour: String, isOld: Bool) -> Data {
        let size = CGSize(width: 240, height: 240)
        return UIGraphicsImageRenderer(size: size).pngData { context in
            UIColor(red: 0.83, green: 0.74, blue: 0.6, alpha: isOld ? 0.85 : 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            for (spot, shade) in [(CGPoint(x: 20, y: 30), UIColor.systemGray), (CGPoint(x: 185, y: 55), .systemBrown),
                                  (CGPoint(x: 40, y: 190), .systemTeal), (CGPoint(x: 180, y: 185), .systemIndigo)] {
                shade.setFill()
                UIBezierPath(ovalIn: CGRect(origin: spot, size: CGSize(width: 40, height: 30))).fill()
            }
            let hold = outline()
            fill(colour).setFill()
            hold.fill()
            UIColor.systemRed.setStroke()
            hold.lineWidth = 7
            hold.stroke()
        }
    }

    private static func outline() -> UIBezierPath {
        let points = [(70, 100), (130, 62), (176, 92), (170, 152), (118, 182), (72, 160)].map { CGPoint(x: $0.0, y: $0.1) }
        let path = UIBezierPath()
        path.move(to: points[0])
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.close()
        return path
    }

    private static func fill(_ colour: String) -> UIColor {
        let colours: [String: UIColor] = [
            "red": .systemRed, "orange": .systemOrange, "yellow": .systemYellow, "green": .systemGreen, "blue": .systemBlue,
            "purple": .systemPurple, "pink": .systemPink, "white": .white, "black": .darkGray,
        ]
        return colours[colour] ?? .lightGray
    }
}
#endif
