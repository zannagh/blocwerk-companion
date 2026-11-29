import Foundation

extension CrossSectionView {
    /// The side view's geometry: the wedge turned so the wall rises left to right, the wall and its hatched band, and the
    /// foot of the tip's perpendicular. Points are in drawing coordinates (y down).
    struct Scene {
        let wedge: [CutPoint2]
        let tip: CutPoint2
        let foot: CutPoint2
        let wallLow: CutPoint2
        let wallHigh: CutPoint2
        let bandC: CutPoint2
        let bandD: CutPoint2
        let drawn: [CutPoint2]

        init(result: WedgeResult, wallAngle: Double) {
            let angle = GeometryMath.radians(wallAngle - 180)
            let cosA = cos(angle)
            let sinA = sin(angle)
            func rotate(_ p: CutPoint2) -> CutPoint2 {
                CutPoint2(x: p.x * cosA - p.y * sinA, y: p.x * sinA + p.y * cosA)
            }
            func screen(_ p: CutPoint2) -> CutPoint2 {
                CutPoint2(x: p.x, y: -p.y)
            }
            let cross = result.crossSection
            let xs = cross.map(\.x)
            let xMin = min(0, xs.min() ?? 0)
            let xMax = max(0, xs.max() ?? 0)
            let span = max(xMax - xMin, result.depth)
            let extra = span * 0.28
            let band = span * 0.32
            let rotated = cross.map(rotate)
            let wallLow = rotate(CutPoint2(x: xMin - extra, y: 0))
            let wallHigh = rotate(CutPoint2(x: xMax + extra, y: 0))
            let bandC = rotate(CutPoint2(x: xMax + extra, y: -band))
            let bandD = rotate(CutPoint2(x: xMin - extra, y: -band))
            let foot = rotate(CutPoint2(x: cross[1].x, y: 0))
            let all = rotated + [wallLow, wallHigh, bandC, bandD, foot]
            wedge = rotated.map(screen)
            tip = screen(rotated[1])
            self.foot = screen(foot)
            self.wallLow = screen(wallLow)
            self.wallHigh = screen(wallHigh)
            self.bandC = screen(bandC)
            self.bandD = screen(bandD)
            // Room for the labels beside the drawing, which are wider than the wedge is tall.
            let allX = all.map(\.x)
            let room = ((allX.max() ?? 0) - (allX.min() ?? 0)) * 0.3
            let middle = ((all.map(\.y).max() ?? 0) + (all.map(\.y).min() ?? 0)) / 2
            drawn = (all + [CutPoint2(x: (allX.min() ?? 0) - room, y: middle), CutPoint2(x: (allX.max() ?? 0) + room, y: middle)])
                .map(screen)
        }
    }
}
