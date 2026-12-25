import UIKit

/// The picked hold's pull arrow: white and thin on a dark casing.
final class HoldPullArrowLayer: CALayer {
    private let casing = CAShapeLayer()
    private let line = CAShapeLayer()

    override init() {
        super.init()
        for (shape, width, colour) in [(casing, 4, UIColor.black.withAlphaComponent(0.65)), (line, 2, .white)]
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

    /// `origin` is the photo's corner in the stage; no arrow shows none.
    func show(_ arrow: HoldArrow?, at origin: CGPoint) {
        let path = arrow.map { arrow in
            let path = CGMutablePath()
            let place = CGAffineTransform(translationX: origin.x, y: origin.y)
            path.addLines(between: [arrow.start, arrow.tip], transform: place)
            path.addLines(between: [arrow.left, arrow.tip, arrow.right], transform: place)
            return path
        }
        casing.path = path
        line.path = path
    }
}
