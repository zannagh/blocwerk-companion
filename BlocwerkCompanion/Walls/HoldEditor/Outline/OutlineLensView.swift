import SwiftUI
import UIKit

/// The round magnifier over the outline being edited: the photo and the line around the changed spot, which is in its
/// middle under a cross, so the line is in it at every zoom.
final class OutlineLensView: UIView {
    static let size = PanelLens.size
    /// The photo is at most this many screen points per pixel of its own: larger only blurs.
    private static let most: CGFloat = 3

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
        crossCasing.path = Self.crossPath
        cross.path = Self.crossPath
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    /// `aim` is the changed spot of the photo, 0..1; `shown` the photo's size on the screen.
    func show(_ photo: UIImage, hold: EditedHold, aim: CGPoint, shown: CGSize) {
        let factor = Self.factor(pixels: photo.size.width * photo.scale, shown: shown.width)
        let size = CGSize(width: shown.width * factor, height: shown.height * factor)
        let origin = CGPoint(x: Self.size / 2 - aim.x * size.width, y: Self.size / 2 - aim.y * size.height)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        photoView.image = photo
        photoView.frame = CGRect(origin: origin, size: size)
        let path = HoldOutline.path(hold, in: size).offsetBy(dx: origin.x, dy: origin.y).cgPath
        casing.path = path
        line.path = path
        CATransaction.commit()
    }

    /// How much larger than on the screen: twice, less where the photo has no more to show, never smaller.
    static func factor(pixels: CGFloat, shown: CGFloat) -> CGFloat {
        let onScreen = shown / max(pixels, 1)
        return max(min(onScreen * 2, most) / max(onScreen, 0.0001), 1)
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
