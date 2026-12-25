import SwiftUI
import UIKit

/// The round magnifier over the outline being edited: the photo and the line around the changed spot, which is in its
/// middle under a cross, or around the brush, which is drawn in its size; so the line is in it at every zoom.
final class OutlineLensView: UIView {
    static let size = PanelLens.size
    /// The photo is at most this many screen points per pixel of its own: larger only blurs.
    private static let most: CGFloat = 3
    /// The brush leaves this much around itself, so that the line at its edge is in the picture.
    private static let aroundBrush: CGFloat = 16

    private let content = UIView()
    private let photoView = UIImageView()
    private let casing = CAShapeLayer()
    private let line = CAShapeLayer()
    private let crossCasing = CAShapeLayer()
    private let cross = CAShapeLayer()

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: Self.size, height: Self.size))
        isUserInteractionEnabled = false
        accessibilityElementsHidden = true
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 6
        layer.shadowOffset = CGSize(width: 0, height: 2)
        content.frame = bounds
        content.clipsToBounds = true
        content.backgroundColor = .black
        content.layer.cornerRadius = Self.size / 2
        content.layer.borderWidth = PanelLens.ring
        content.layer.borderColor = UIColor.white.cgColor
        photoView.contentMode = .scaleToFill
        addSubview(content)
        content.addSubview(photoView)
        for (shape, width, colour) in [
            (casing, 5, UIColor.black.withAlphaComponent(0.8)), (line, 2.4, .white),
            (crossCasing, 4, UIColor.black.withAlphaComponent(0.7)), (cross, 1.8, UIColor(Color.bwAccent)),
        ] as [(CAShapeLayer, CGFloat, UIColor)] {
            shape.fillColor = nil
            shape.lineWidth = width
            shape.lineJoin = .round
            shape.strokeColor = colour.cgColor
            content.layer.addSublayer(shape)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    /// `aim` is the spot of the photo in the middle, 0..1; `shown` the photo's size on the screen; `brush` the radius there.
    /// `hold` is the one being shaped; of `others` the outlines that reach into the circle are drawn.
    func show(
        _ photo: UIImage, hold: EditedHold?, others: [EditedHold] = [], aim: CGPoint, shown: CGSize, brush: CGFloat? = nil
    ) {
        let factor = Self.factor(pixels: photo.size.width * photo.scale, shown: shown.width, brush: brush)
        let size = CGSize(width: shown.width * factor, height: shown.height * factor)
        let origin = CGPoint(x: Self.size / 2 - aim.x * size.width, y: Self.size / 2 - aim.y * size.height)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        photoView.image = photo
        photoView.frame = CGRect(origin: origin, size: size)
        let path = outlines(hold, others, size: size, origin: origin)
        casing.path = path
        line.path = path
        let mark = brush.map { Self.ringPath($0 * factor) } ?? Self.crossPath
        crossCasing.path = mark
        cross.path = mark
        CATransaction.commit()
    }

    private func outlines(_ hold: EditedHold?, _ others: [EditedHold], size: CGSize, origin: CGPoint) -> CGPath {
        let path = CGMutablePath()
        for one in [hold].compactMap(\.self) + others {
            let outline = HoldOutline.path(one, in: size).offsetBy(dx: origin.x, dy: origin.y)
            if outline.boundingRect.intersects(bounds) {
                path.addPath(outline.cgPath)
            }
        }
        return path
    }

    /// How much larger than on the screen: twice, less where the photo has no more to show, never smaller, but for a
    /// brush that would not fit in.
    static func factor(pixels: CGFloat, shown: CGFloat, brush: CGFloat? = nil) -> CGFloat {
        let onScreen = shown / max(pixels, 1)
        let factor = max(min(onScreen * 2, most) / max(onScreen, 0.0001), 1)
        return brush.map { min(factor, (size / 2 - aroundBrush) / $0) } ?? factor
    }

    private static func ringPath(_ radius: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: size / 2 - radius, y: size / 2 - radius, width: radius * 2, height: radius * 2), transform: nil)
    }

    private static let crossPath: CGPath = {
        let middle = size / 2
        let path = CGMutablePath()
        path.addEllipse(in: CGRect(x: middle - 7, y: middle - 7, width: 14, height: 14))
        for (x, y) in [(1, 0), (-1, 0), (0, 1), (0, -1)] as [(CGFloat, CGFloat)] {
            path.move(to: CGPoint(x: middle + x * 7, y: middle + y * 7))
            path.addLine(to: CGPoint(x: middle + x * 15, y: middle + y * 15))
        }
        return path
    }()
}
