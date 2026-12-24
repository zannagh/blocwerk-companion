import UIKit

/// The holds' names on the photo: white with a dark edge, just above the hold, the same size at every zoom.
enum HoldNames {
    private static let font = UIFont.systemFont(ofSize: 12, weight: .semibold)
    /// Room for the edge around the letters.
    private static let pad: CGFloat = 1.5

    static func size(_ name: String) -> CGSize {
        let text = (name as NSString).size(withAttributes: [.font: font])
        return CGSize(width: ceil(text.width) + 2 * pad, height: ceil(text.height) + 2 * pad)
    }

    static func frame(_ size: CGSize, above hold: CGRect) -> CGRect {
        CGRect(x: hold.midX - size.width / 2, y: hold.minY - size.height, width: size.width, height: size.height)
    }

    /// The names that are drawn, the largest hold's first: one that would overlap a name already there is left out.
    static func placed(
        _ holds: [(name: String, box: CGRect)], taken: [CGRect] = [], size: (String) -> CGSize = size
    ) -> [HoldNameLabel] {
        var taken = taken
        return holds.sorted { $0.box.width * $0.box.height > $1.box.width * $1.box.height }.compactMap { hold in
            let label = HoldNameLabel(name: hold.name, frame: frame(size(hold.name), above: hold.box))
            guard !taken.contains(where: { $0.intersects(label.frame) }) else {
                return nil
            }
            taken.append(label.frame)
            return label
        }
    }

    /// Into the current graphics context.
    static func draw(_ label: HoldNameLabel) {
        let at = CGPoint(x: label.frame.minX + pad, y: label.frame.minY + pad)
        UIGraphicsGetCurrentContext()?.setLineJoin(.round)
        // The edge first: drawn with the letters it would eat into them.
        (label.name as NSString).draw(at: at, withAttributes: [.font: font, .strokeColor: HighlightLook.edge, .strokeWidth: 25])
        (label.name as NSString).draw(at: at, withAttributes: [.font: font, .foregroundColor: UIColor.white])
    }

    static func image(_ name: String) -> UIImage {
        let size = size(name)
        return UIGraphicsImageRenderer(size: size).image { _ in
            draw(HoldNameLabel(name: name, frame: CGRect(origin: .zero, size: size)))
        }
    }
}
