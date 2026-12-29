import UIKit

/// The panel photo with the wall's border on it, under the holds, in the web's orange dashes.
final class HoldPhotoView: UIImageView {
    private let line = CAShapeLayer()
    /// The border's points, 0..1 of the photo; empty draws nothing.
    var border: [CGPoint] = [] {
        didSet {
            if border != oldValue {
                setNeedsLayout()
            }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        line.fillColor = nil
        line.strokeColor = HoldPhotoView.colour.cgColor
        layer.addSublayer(line)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    private static let colour = UIColor(red: 1, green: 0x98 / 255, blue: 0, alpha: 1)

    override func layoutSubviews() {
        super.layoutSubviews()
        let size = bounds.size
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // As the web's line: 0.3 % of the photo's width, but never too thin to see.
        line.lineWidth = max(1.5, size.width * 0.003)
        line.lineDashPattern = [NSNumber(value: Double(size.width * 0.01)), NSNumber(value: Double(size.width * 0.005))]
        let path = CGMutablePath()
        if !border.isEmpty {
            path.addLines(between: border.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) })
            path.closeSubpath()
        }
        line.path = path
        CATransaction.commit()
    }
}
