import UIKit

/// The picked hold while its outline is edited: the line, light around the accent so it shows on any photo, and a dot on
/// every point a finger can take, or the brush under the finger.
final class OutlinePointsLayer: CALayer {
    static let dot: CGFloat = 9
    /// Under the eraser the points are only there to be aimed at.
    static let aimDot: CGFloat = 4.5
    static let pickedDot: CGFloat = 12

    private let casing = CAShapeLayer()
    private let line = CAShapeLayer()
    private let dots = CAShapeLayer()
    private let picked = CAShapeLayer()
    private let brushCasing = CAShapeLayer()
    private let brush = CAShapeLayer()

    override init() {
        super.init()
        casing.lineWidth = 4
        line.lineWidth = 1.5
        brushCasing.lineWidth = 3.5
        brushCasing.strokeColor = UIColor.black.withAlphaComponent(0.7).cgColor
        brush.lineWidth = 1.5
        brush.strokeColor = UIColor.white.cgColor
        for shape in [casing, line, brushCasing, brush] {
            shape.fillColor = nil
            shape.lineJoin = .round
        }
        for shape in [dots, picked] {
            shape.lineWidth = 2.2
        }
        [casing, line, dots, picked, brushCasing, brush].forEach(addSublayer)
    }

    override init(layer: Any) {
        super.init(layer: layer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    func show(_ outline: CGPath, dots spots: [CGPoint], picked spot: CGPoint?, radius: CGFloat, accent: CGColor) {
        isHidden = false
        casing.path = outline
        line.path = outline
        casing.strokeColor = UIColor.white.cgColor
        line.strokeColor = accent
        dots.path = Self.circles(at: spots, radius: radius)
        dots.fillColor = UIColor.white.cgColor
        dots.strokeColor = accent
        picked.path = Self.circles(at: spot.map { [$0] } ?? [], radius: Self.pickedDot)
        picked.fillColor = accent
        picked.strokeColor = UIColor.white.cgColor
    }

    /// No radius: no brush.
    func showBrush(at spot: CGPoint, radius: CGFloat?, erases: Bool) {
        let path = radius.map { Self.circles(at: [spot], radius: $0) }
        brushCasing.path = path
        brush.path = path
        brush.fillColor = (erases ? UIColor.black.withAlphaComponent(0.28) : UIColor.white.withAlphaComponent(0.22)).cgColor
    }

    private static func circles(at spots: [CGPoint], radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        for spot in spots {
            path.addEllipse(in: CGRect(x: spot.x - radius, y: spot.y - radius, width: radius * 2, height: radius * 2))
        }
        return path
    }
}
