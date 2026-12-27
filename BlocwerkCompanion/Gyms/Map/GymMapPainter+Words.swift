import SwiftUI

/// A section's pills and a floor's labels, written where `GymMapWords` found room for them.
extension GymMapPainter {
    func write(_ word: GymMapWord, alpha: CGFloat, in context: GraphicsContext) {
        var context = context
        context.opacity = alpha
        let at = viewport.screen(word.spot)
        context.translateBy(x: at.x, y: at.y)
        var top = -GymMapTextGroup.size(of: word.groups).height / 2
        for group in word.groups {
            if group.isPill {
                let shape = Path(
                    roundedRect: CGRect(x: -group.width / 2, y: top, width: group.width, height: group.height),
                    cornerRadius: min(group.height / 2, 12))
                context.fill(shape, with: .color(.bwMapFloor))
                stroke(shape, .bwMapLine, 1, in: context)
            }
            var line = top + (group.isPill ? GymMapTextGroup.padY : 0)
            for text in group.lines {
                let color: Color = switch text.tone {
                case .heading: .bwTextHeading
                case .text: .bwText
                case .soft: .bwTextSecondary
                }
                let drawn = Text(text.text).font(Font(Self.font(size: text.size, weight: text.weight))).foregroundStyle(color)
                context.draw(drawn, at: CGPoint(x: 0, y: line + text.height / 2))
                line += text.height
            }
            top += group.height + GymMapTextGroup.gap
        }
    }
}
