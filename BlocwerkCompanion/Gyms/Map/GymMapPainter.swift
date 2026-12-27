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
        let shown = GymMapDot.tappable(picture.dots, scale: viewport.scale, open: picture.open, isFiltered: picture.isFiltered)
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
            case .dots: picture.dots.forEach { dot($0, in: context) }
            case .words: words(in: context, over: shown, isMoving: isMoving, memo: memo)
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

    private func words(in context: GraphicsContext, over dots: [GymMapDot], isMoving: Bool, memo: GymMapWordMemo) {
        let taken = dots.map { dot in
            let at = viewport.screen(dot.at)
            let reach = dotRadius(dot)
            return CGRect(x: at.x - reach, y: at.y - reach, width: reach * 2, height: reach * 2)
        }
        var finder = GymMapWords(viewport: viewport) { line in
            (line.text as NSString).size(withAttributes: [.font: Self.font(size: line.size, weight: line.weight)]).width
        }
        if picture.cutsNames, let size {
            let canvas = CGRect(origin: .zero, size: size).insetBy(dx: -2, dy: -2)
            let (from, to) = (viewport.floor(canvas.origin), viewport.floor(CGPoint(x: canvas.maxX, y: canvas.maxY)))
            finder.shown = CGRect(x: from.x, y: from.y, width: to.x - from.x, height: to.y - from.y)
        }
        let again = !isMoving || memo.floorId != picture.floorId
        if again {
            (memo.floorId, memo.words) = (picture.floorId, finder.search(picture, taken: taken))
        }
        for word in again ? memo.words : finder.stillFitting(memo.words, in: picture, taken: taken) {
            write(word, in: context)
        }
    }

    private func write(_ word: GymMapWord, in context: GraphicsContext) {
        var context = context
        let at = viewport.screen(word.spot)
        context.translateBy(x: at.x, y: at.y)
        if word.isTurned {
            context.rotate(by: .degrees(-90))
        }
        var top = -word.lines.reduce(0) { $0 + $1.height } / 2
        for line in word.lines {
            let color: Color = switch line.tone {
            case .heading: .bwTextHeading
            case .text: .bwText
            case .soft: .bwTextSecondary
            }
            let text = Text(line.text).font(Font(Self.font(size: line.size, weight: line.weight))).foregroundStyle(color)
            context.draw(text, at: CGPoint(x: 0, y: top + line.height / 2))
            top += line.height
        }
    }

    /// The default text size whatever the reader's: the shapes do not grow with it.
    static func font(size: CGFloat, weight: CGFloat) -> UIFont {
        BWFontFactory.font(
            for: BWTextStyle(face: .manrope, size: size, weight: weight),
            traits: UITraitCollection(preferredContentSizeCategory: .large))
    }
}
