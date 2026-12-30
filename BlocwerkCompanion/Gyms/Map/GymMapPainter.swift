import SwiftUI
import UIKit

/// Draws a floor, layer by layer as `GymMapLayer` lists them.
@MainActor
struct GymMapPainter {
    let picture: GymMapPicture
    let viewport: GymMapViewport

    /// The canvas, for names that have to stay on it.
    var size: CGSize?

    func draw(in context: GraphicsContext, isMoving: Bool, memo: GymMapWordMemo) {
        for layer in GymMapLayer.allCases {
            switch layer {
            case .floor: floor(in: context)
            case .mats: zones(picture.mats, fill: .bwMapMats, edge: .bwMapMatsEdge, in: context)
            case .sections: sections(in: context)
            case .climbing: zones(picture.climbing, fill: .bwMapClimb, edge: .bwMapClimbEdge, in: context)
            case .stairs: stairs(in: context)
            case .outline: outline(in: context)
            case .walls: walls(in: context)
            case .open: openLine(in: context)
            case .dots: GymMapDot.shown(in: picture, scale: viewport.scale).forEach { dot($0, in: context) }
            case .words: words(in: context, isMoving: isMoving, memo: memo)
            }
        }
    }

    /// The dot's radius on the screen: the chosen section's and a filtered floor's are never tiny.
    func dotRadius(_ dot: GymMapDot) -> CGFloat {
        GymMapDot.radius(
            scale: viewport.scale, isLarge: picture.hasLargeDots, isChosen: picture.isFiltered || dot.sectionId == picture.open)
    }

    func path(_ points: [CGPoint], closed: Bool) -> Path {
        Path { path in
            path.addLines(points.map(viewport.screen))
            if closed {
                path.closeSubpath()
            }
        }
    }

    func stroke(_ path: Path, _ color: Color, _ width: CGFloat, in context: GraphicsContext) {
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// What the words keep clear of: the dots a tap can mean. A tiny one may be covered.
    func keptClear() -> [CGRect] {
        GymMapDot.tappable(picture.dots, scale: viewport.scale, open: picture.open, isFiltered: picture.isFiltered).map { dot in
            let at = viewport.screen(dot.at)
            let reach = dotRadius(dot)
            return CGRect(x: at.x - reach, y: at.y - reach, width: reach * 2, height: reach * 2)
        }
    }

    private func words(in context: GraphicsContext, isMoving: Bool, memo: GymMapWordMemo) {
        let taken = keptClear()
        var finder = GymMapWords(viewport: viewport) { line in
            (line.text as NSString).size(withAttributes: [.font: Self.font(size: line.size, weight: line.weight)]).width
        }
        finder.canvas = size.map { GymMapWords.frame(of: picture, in: $0, at: viewport) }
        if picture.cutsNames, let size {
            let canvas = CGRect(origin: .zero, size: size).insetBy(dx: -2, dy: -2)
            let (from, to) = (viewport.floor(canvas.origin), viewport.floor(CGPoint(x: canvas.maxX, y: canvas.maxY)))
            finder.shown = CGRect(x: from.x, y: from.y, width: to.x - from.x, height: to.y - from.y)
        }
        // The pills are not searched once they have faded away.
        let alpha = GymMapWords.alpha(of: picture, scale: viewport.scale)
        let again = !isMoving || memo.floorId != picture.floorId || memo.isNamed != (alpha > 0) || memo.open != picture.open
        if again {
            let found = finder.search(picture, taken: taken, isNamed: alpha > 0)
            (memo.floorId, memo.isNamed, memo.open, memo.words) = (picture.floorId, alpha > 0, picture.open, found)
        }
        for word in again ? memo.words : finder.stillFitting(memo.words, in: picture, taken: taken) {
            write(word, alpha: word.fades ? alpha : 1, in: context)
        }
    }

    /// The default text size whatever the reader's: the shapes do not grow with it.
    static func font(size: CGFloat, weight: CGFloat) -> UIFont {
        BWFontFactory.font(
            for: BWTextStyle(face: .manrope, size: size, weight: weight),
            traits: UITraitCollection(preferredContentSizeCategory: .large))
    }
}
