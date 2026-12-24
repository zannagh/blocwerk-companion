import CoreGraphics

/// The brush and the eraser: an outline after a painted stroke. Only the part that hangs together with the hold stays,
/// and it never has a hole. The numbers are the web editor's (`shape-brush.js`).
enum OutlineBrush {
    /// The new outline, wound like the old one, and whether the stroke did anything to it; nil when nothing sensible is
    /// left. All in points on the screen.
    ///
    /// Nothing reaches beyond `frame`, the photo's: cells whose centre is beyond it are emptied, once after the old outline
    /// is drawn and again after the stroke is. The traced line still runs up to half a cell beyond, so its points are moved
    /// onto the edge, before they are thinned: thinning then sees to it that the line does not cross itself.
    static func apply(
        _ stroke: [OutlineRaster.Dab], to outline: [CGPoint], subtracts: Bool, within frame: CGRect? = nil
    ) -> (outline: [CGPoint], changed: Bool)? {
        guard !stroke.isEmpty, outline.count >= 3 else {
            return nil
        }
        var grid = OutlineRaster(outline: outline, stroke: stroke, subtracts: subtracts)
        grid.fill(outline)
        frame.map { grid.clear(beyond: $0) }
        let original = grid.mask
        grid.paint(stroke, solid: !subtracts)
        frame.map { grid.clear(beyond: $0) }
        guard grid.keepMainPart(of: original) else {
            return nil
        }
        grid.fillHoles()
        guard var loop = OutlineTrace.longest(in: grid) else {
            return nil
        }
        if let frame {
            loop = loop.map { CGPoint(x: min(max($0.x, frame.minX), frame.maxX), y: min(max($0.y, frame.minY), frame.maxY)) }
        }
        guard let out = OutlineTrace.simplified(loop, cell: grid.cell) else {
            return nil
        }
        let isWoundAlike = (OutlineGeometry.signedArea(out) > 0) == (OutlineGeometry.signedArea(outline) > 0)
        return (isWoundAlike ? out : out.reversed(), grid.mask != original)
    }
}
