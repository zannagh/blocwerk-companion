import CoreGraphics

/// The brush and the eraser: an outline after a painted stroke. Only the part that hangs together with the hold stays,
/// and it never has a hole. The numbers are the web editor's (`shape-brush.js`).
enum OutlineBrush {
    /// The new outline, wound like the old one, and whether the stroke did anything to it; nil when nothing sensible is
    /// left. All in points on the screen.
    static func apply(_ stroke: [OutlineRaster.Dab], to outline: [CGPoint], subtracts: Bool) -> (outline: [CGPoint], changed: Bool)? {
        guard !stroke.isEmpty, outline.count >= 3 else {
            return nil
        }
        var grid = OutlineRaster(outline: outline, stroke: stroke, subtracts: subtracts)
        grid.fill(outline)
        let original = grid.mask
        grid.paint(stroke, solid: !subtracts)
        guard grid.keepMainPart(of: original) else {
            return nil
        }
        grid.fillHoles()
        guard let loop = OutlineTrace.longest(in: grid), let out = OutlineTrace.simplified(loop, cell: grid.cell) else {
            return nil
        }
        let isWoundAlike = (OutlineGeometry.signedArea(out) > 0) == (OutlineGeometry.signedArea(outline) > 0)
        return (isWoundAlike ? out : out.reversed(), grid.mask != original)
    }
}
