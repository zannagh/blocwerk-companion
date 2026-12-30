import UIKit

/// Blue, which no direction that somebody set is; a guess is dashed. The chosen hold's is brighter and lies on top.
extension HoldPullSuggestionLayout {
    private static let blue = UIColor(red: 124 / 255, green: 200 / 255, blue: 1, alpha: 1)
    private static let bright = UIColor(red: 201 / 255, green: 232 / 255, blue: 1, alpha: 1)
    private static let edge = UIColor(red: 8 / 255, green: 12 / 255, blue: 28 / 255, alpha: 0.75)

    func draw(on photo: CGRect, in context: CGContext) {
        context.saveGState()
        context.translateBy(x: photo.minX, y: photo.minY)
        context.setLineJoin(.round)
        for isChosen in [false, true] {
            let own = places.filter { $0.isChosen == isChosen }
            for isGuess in [false, true] {
                let arrows = own.filter { !$0.arrow.isQuestion && $0.isGuess == isGuess }.map(\.arrow)
                drawArrows(arrows, isGuess: isGuess, isChosen: isChosen, in: context)
            }
            own.filter(\.arrow.isQuestion).forEach { drawQuestion(at: $0.arrow.tip, in: context) }
        }
        context.restoreGState()
    }

    private func drawArrows(_ arrows: [RecognitionArrow], isGuess: Bool, isChosen: Bool, in context: CGContext) {
        guard !arrows.isEmpty else {
            return
        }
        let shafts = CGMutablePath(), heads = CGMutablePath()
        for arrow in arrows {
            let ends = arrow.headEnds(measures)
            shafts.addLines(between: [arrow.start, arrow.tip])
            heads.addLines(between: [ends.0, arrow.tip, ends.1])
        }
        for (color, width) in [(Self.edge, 4.6), (isChosen ? Self.bright : Self.blue, isChosen ? 2.6 : 2.1)] {
            context.setStrokeColor(color.cgColor)
            context.setLineWidth(width)
            context.setLineCap(isGuess ? .butt : .round)
            context.setLineDash(phase: 0, lengths: isGuess ? [4, 3] : [])
            context.addPath(shafts)
            context.strokePath()
            context.setLineCap(.round)
            context.setLineDash(phase: 0, lengths: [])
            context.addPath(heads)
            context.strokePath()
        }
    }

    private func drawQuestion(at point: CGPoint, in context: CGContext) {
        let radius = measures.questionRadius
        let circle = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
        context.setFillColor(Self.edge.cgColor)
        context.fillEllipse(in: circle)
        context.setStrokeColor(Self.blue.cgColor)
        context.setLineWidth(1.2)
        context.strokeEllipse(in: circle)
        let sign = NSAttributedString(string: "?", attributes: [
            .font: UIFont.systemFont(ofSize: radius * 1.45, weight: .bold), .foregroundColor: Self.blue,
        ])
        let size = sign.size()
        sign.draw(at: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2))
    }
}
