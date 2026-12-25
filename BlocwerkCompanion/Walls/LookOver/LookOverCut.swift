import SwiftUI
import UIKit

/// A square of the photo around a hold with its outline, cut on the phone, to lay beside the instance's picture of the
/// old hold.
enum LookOverCut {
    private static let side: CGFloat = 480

    static func image(of hold: LookOverPanelHold, on photo: UIImage) -> UIImage {
        let outline = hold.path(in: photo.size)
        let box = outline.boundingRect
        let span = max(box.width, box.height, 1) * 1.7
        let scale = side / span
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            context.cgContext.scaleBy(x: scale, y: scale)
            context.cgContext.translateBy(x: span / 2 - box.midX, y: span / 2 - box.midY)
            photo.draw(at: .zero)
            let line = UIBezierPath(cgPath: outline.cgPath)
            line.lineJoinStyle = .round
            UIColor.white.setStroke()
            line.lineWidth = 12 / scale
            line.stroke()
            UIColor(Color.bwAccent).setStroke()
            line.lineWidth = 7 / scale
            line.stroke()
        }
    }
}
