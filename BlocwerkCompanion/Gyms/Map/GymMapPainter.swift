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
        let shown = GymMapDot.shown(picture.dots, scale: viewport.scale, open: picture.open, isFiltered: picture.isFiltered)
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
            case .dots: shown.forEach { dot($0, in: context) }
            case .words: words(in: context, over: shown, isMoving: isMoving, memo: memo)
            }
        }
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

    private func dot(_ dot: GymMapDot, in context: GraphicsContext) {
        let at = viewport.screen(dot.at)
        let radius = GymMapDot.radius(scale: viewport.scale, isLarge: picture.hasLargeDots)
        for (index, key) in dot.colors.enumerated() {
            let turn = 360 / Double(dot.colors.count)
            let slice = Path { path in
                if dot.colors.count > 1 {
                    path.move(to: at)
                }
                path.addArc(
                    center: at, radius: radius, startAngle: .degrees(Double(index) * turn - 90),
                    endAngle: .degrees(Double(index + 1) * turn - 90), clockwise: false)
            }
            context.fill(slice, with: .color(HoldPalette.rgb(HoldPalette.color(key).hex)))
        }
        let rim = Path(ellipseIn: CGRect(x: at.x - radius, y: at.y - radius, width: radius * 2, height: radius * 2))
        stroke(rim, .bwTextHeading, 1.6, in: context)
        if radius > 7, let grade = dot.grade {
            letters(grade, on: dot.colors, at: at, in: context)
        }
    }

    private func letters(_ grade: String, on colors: [String], at: CGPoint, in context: GraphicsContext) {
        let font = Font(Self.font(size: grade.count > 2 ? 10 : 11.5, weight: 750))
        let isWhite = colors.count > 1 || GymMapDot.takesWhiteLetters(on: HoldPalette.color(colors.first).hex)
        let dark = Color(red: 0.08, green: 0.08, blue: 0.12)
        let text = { (color: Color) in Text(grade).font(font).foregroundStyle(color) }
        // No one colour stands out on four: a dark edge round the letters.
        if colors.count > 1 {
            for step in 0..<8 {
                let angle = Double(step) * .pi / 4
                context.draw(text(dark), at: CGPoint(x: at.x + cos(angle) * 1.5, y: at.y + sin(angle) * 1.5))
            }
        }
        context.draw(text(isWhite ? .white : dark), at: at)
    }

    private func words(in context: GraphicsContext, over dots: [GymMapDot], isMoving: Bool, memo: GymMapWordMemo) {
        let radius = GymMapDot.radius(scale: viewport.scale, isLarge: picture.hasLargeDots)
        let taken = dots.map { dot in
            let at = viewport.screen(dot.at)
            return CGRect(x: at.x - radius, y: at.y - radius, width: radius * 2, height: radius * 2)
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
    private static func font(size: CGFloat, weight: CGFloat) -> UIFont {
        BWFontFactory.font(
            for: BWTextStyle(face: .manrope, size: size, weight: weight),
            traits: UITraitCollection(preferredContentSizeCategory: .large))
    }
}
