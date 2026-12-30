import SwiftUI
import UIKit

/// All holds but the picked one, drawn once for a viewport. While a finger moves or zooms the photo the layer is only
/// transformed: redrawing hundreds of outlines takes longer than a frame.
final class HoldLayerView: UIView {
    /// How far the layer reaches past the stage on each side, as a share of it, so a pan shows holds before the redraw.
    static let margin: CGFloat = 0.25

    private var holds: [EditedHold] = []
    /// The picked hold, drawn elsewhere: its name has its place first.
    private var picked: EditedHold?
    private var marked: [UUID] = []
    private var showsOutlines = true
    private var named: [EditedHold] = []
    private var pulled: [EditedHold] = []
    private var colourMarked: [EditedHold] = []
    private var lit: [UUID: HighlightLook]?
    private var numbers: [UUID: Int] = [:]
    private var unsaved: Set<UUID> = []
    private let suggestions = HoldPullSuggestionPlaces()
    private(set) var drawn: StageViewport?

    func show(_ state: HoldStageState, viewport: StageViewport) {
        holds = HoldPile.backToFront(state.others)
        picked = state.picked
        marked = state.marked
        showsOutlines = state.showsOutlines
        named = state.named
        pulled = state.pulled
        colourMarked = state.colourMarked
        lit = state.lit
        numbers = state.numbers
        unsaved = state.unsaved
        drawn = viewport
        suggestions.place(state, size: viewport.size) { [weak self] in self?.setNeedsDisplay() }
        transform = .identity
        setNeedsDisplay()
    }

    /// The names here made room for the picked hold as it was: once it rests elsewhere or has another name, they have to
    /// again. Not while it is still edited, which would redraw on every frame.
    func hasStaleNames(for state: HoldStageState) -> Bool {
        state.showsNames && !state.isEditingPicked && picked != state.picked
    }

    override func draw(_ rect: CGRect) {
        guard let drawn, let context = UIGraphicsGetCurrentContext() else {
            return
        }
        let inset = CGPoint(x: (bounds.width - drawn.view.width) / 2, y: (bounds.height - drawn.view.height) / 2)
        let photo = drawn.frame.offsetBy(dx: inset.x, dy: inset.y)
        if let lit {
            let marks = holds.compactMap { hold in
                lit[hold.id].map { HoldHighlightMark(look: $0, path: Self.path(hold, on: photo), number: numbers[hold.id]) }
            }
            HoldHighlightDrawing.draw(marks, photo: photo, in: context, rect: rect)
        }
        if showsOutlines || lit != nil {
            drawLines(on: photo, in: context, rect: rect)
        }
        // The last outline may have left its dashes.
        context.setLineDash(phase: 0, lengths: [])
        for mark in HoldColourMark.placed(colourMarked, on: photo) where mark.frame.intersects(rect) {
            mark.draw()
        }
        HoldPullNotch.draw(pulled, on: photo, in: context)
        suggestions.places?.draw(on: photo, in: context)
        if !named.isEmpty {
            drawNames(on: photo, rect: rect)
        }
    }

    private func drawLines(on photo: CGRect, in context: CGContext, rect: CGRect) {
        // Under a highlight the holds' own lines step back, but for the reader's unsaved ones.
        for hold in holds where lit == nil || marked.contains(hold.id) || (unsaved.contains(hold.id) && lit?[hold.id]?.isFaint != false) {
            let path = Self.path(hold, on: photo)
            guard path.boundingRect.intersects(rect) else {
                continue
            }
            let stroke = marked.contains(hold.id) ? Color.orange : HoldPalette.stroke(hold.color)
            context.addPath(path.cgPath)
            context.setFillColor(UIColor(HoldPalette.fill(hold.color, alpha: 0.2)).cgColor)
            context.fillPath(using: .evenOdd)
            context.addPath(path.cgPath)
            context.setStrokeColor(UIColor(stroke).cgColor)
            context.setLineWidth(1.5)
            context.setLineDash(phase: 0, lengths: HoldOutline.dash(hold, in: photo.size))
            context.strokePath()
        }
    }

    private func drawNames(on photo: CGRect, rect: CGRect) {
        let names = named.compactMap { hold in hold.name.map { (name: $0, box: Self.path(hold, on: photo).boundingRect) } }
        let taken = picked.flatMap { hold in
            hold.name.map { HoldNames.frame(HoldNames.size($0), above: Self.path(hold, on: photo).boundingRect) }
        }
        for label in HoldNames.placed(names, taken: taken.map { [$0] } ?? []) where label.frame.intersects(rect) {
            HoldNames.draw(label)
        }
    }

    private static func path(_ hold: EditedHold, on photo: CGRect) -> Path {
        HoldOutline.path(hold, in: photo.size).offsetBy(dx: photo.minX, dy: photo.minY)
    }
}
