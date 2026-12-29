import UIKit

/// The picked hold's arrows: white and thin on a dark casing. Under them the "Pull" tool's marks on the other holds.
final class HoldPullArrowLayer: CALayer {
    private let casing = CAShapeLayer()
    private let line = CAShapeLayer()
    private let dots = CAShapeLayer()
    private let axisCasing = CAShapeLayer()
    private let axes = CAShapeLayer()

    override init() {
        super.init()
        dots.fillColor = UIColor.white.cgColor
        dots.strokeColor = UIColor.black.withAlphaComponent(0.65).cgColor
        addSublayer(dots)
        for (shape, width, colour) in [
            (axisCasing, 4, UIColor.black.withAlphaComponent(0.65)), (axes, 2, .white),
            (casing, 4, UIColor.black.withAlphaComponent(0.65)), (line, 2, .white),
        ]
            as [(CAShapeLayer, CGFloat, UIColor)] {
            shape.fillColor = nil
            shape.lineWidth = width
            shape.lineCap = .round
            shape.lineJoin = .round
            shape.strokeColor = colour.cgColor
            addSublayer(shape)
        }
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    /// `origin` is the photo's corner in the stage.
    func show(_ arrows: [HoldArrow], at origin: CGPoint) {
        let path = Self.path(arrows, at: origin)
        casing.path = path
        line.path = path
    }

    /// `middles` and `arrows` are in points of the photo.
    func showMarks(dots middles: [CGPoint], axes arrows: [HoldArrow], at origin: CGPoint) {
        let path = CGMutablePath()
        for middle in middles {
            path.addEllipse(in: CGRect(x: origin.x + middle.x - 3.5, y: origin.y + middle.y - 3.5, width: 7, height: 7))
        }
        dots.path = path
        let lines = Self.path(arrows, at: origin)
        axisCasing.path = lines
        axes.path = lines
    }

    private static func path(_ arrows: [HoldArrow], at origin: CGPoint) -> CGPath {
        let path = CGMutablePath()
        let place = CGAffineTransform(translationX: origin.x, y: origin.y)
        for arrow in arrows {
            path.addLines(between: [arrow.start, arrow.tip], transform: place)
            path.addLines(between: [arrow.left, arrow.tip, arrow.right], transform: place)
        }
        return path
    }
}
